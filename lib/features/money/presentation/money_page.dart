import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/utils/dates.dart';
import '../domain/allocation.dart';
import 'money_cubit.dart';
import 'money_plan_actions.dart';
import 'money_plan_cubit.dart';
import 'money_plan_state.dart';
import 'money_state.dart';
import 'widgets/add_income_sheet.dart';
import 'widgets/allocation_settings_sheet.dart';
import 'widgets/allocation_sheet.dart';
import 'widgets/category_budgets.dart';
import 'widgets/envelopes_card.dart';
import 'widgets/expense_sheet.dart';
import 'widgets/limits_sheet.dart';
import 'widgets/money_format.dart';
import 'widgets/month_hero.dart';
import 'widgets/rate_sheet.dart';
import 'widgets/receivables_card.dart';
import 'widgets/runway_card.dart';
import 'widgets/subscriptions_card.dart';
import 'widgets/transaction_lists.dart';

/// "الفلوس": this month at a glance (UX §4.8). There is no FAB here on
/// purpose: the shell's (+) already logs expenses and income, and a second
/// add button was one of the v1 complaints (UX §1.5).
class MoneyPage extends StatelessWidget {
  const MoneyPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<MoneyCubit>()..load()),
      BlocProvider(create: (_) => sl<MoneyPlanCubit>()..load()),
    ],
    child: const MoneyView(),
  );
}

class MoneyView extends StatelessWidget {
  const MoneyView({super.key});

  Future<void> _addIncome(BuildContext context) async {
    final cubit = context.read<MoneyCubit>();
    final draft = await showAddIncomeSheet(context);
    if (draft == null) return;
    final income = await cubit.addIncome(
      amount: draft.amount,
      currency: draft.currency,
      source: draft.source,
      date: draft.date,
      note: draft.note,
    );
    if (!context.mounted) return;
    // J4: suggest the split right away ("the same day, before any spending").
    var split = false;
    final settings = cubit.allocationSettings;
    if (!settings.isOff) {
      final choice = await showAllocationSheet(
        context,
        income: income,
        settings: settings,
      );
      if (choice is AllocationConfirmed) {
        await cubit.setAllocation(income, choice.parts);
        split = true;
      }
    }
    if (!context.mounted) return;
    final amount = MoneyFormat.amount(income.amount, income.currency);
    showDsUndoSnackBar(
      context,
      message: split
          ? MoneyStrings.incomeAndSplitSaved(amount)
          : MoneyStrings.incomeSaved(amount),
      // Deleting the row removes its split too (same row).
      onUndo: () => unawaited(cubit.deleteIncome(income)),
    );
  }

  /// Tap on an income row: split it, re-split it, or remove the split.
  Future<void> _splitIncome(BuildContext context, Income income) async {
    final cubit = context.read<MoneyCubit>();
    final choice = await showAllocationSheet(
      context,
      income: income,
      settings: cubit.allocationSettings,
    );
    if (choice == null) return;
    final before = AllocationMath.fromJson(income.allocation);
    final parts = switch (choice) {
      AllocationConfirmed(:final parts) => parts,
      AllocationCleared() => null,
    };
    final updated = await cubit.setAllocation(income, parts);
    if (!context.mounted) return;
    showDsUndoSnackBar(
      context,
      message: parts == null
          ? MoneyStrings.allocationCleared
          : MoneyStrings.allocationSaved,
      onUndo: () => unawaited(
        cubit.setAllocation(updated, before.isEmpty ? null : before),
      ),
    );
  }

  Future<void> _editPercents(BuildContext context) async {
    final cubit = context.read<MoneyCubit>();
    final s = await showAllocationSettingsSheet(
      context,
      current: cubit.allocationSettings,
    );
    if (s == null) return;
    await cubit.setAllocationSettings(s);
    if (context.mounted) {
      showDsUndoSnackBar(context, message: MoneyStrings.percentsSaved);
    }
  }

  /// Tap on an expense row: the "مصروف شغل" switch (J6).
  Future<void> _openExpense(BuildContext context, Expense expense) async {
    final cubit = context.read<MoneyCubit>();
    final isWork = await showExpenseSheet(context, expense);
    if (isWork == null) return;
    await cubit.setWork(expense, isWork: isWork);
    if (!context.mounted) return;
    showDsUndoSnackBar(
      context,
      message: isWork ? MoneyStrings.markedWork : MoneyStrings.markedPersonal,
      onUndo: () => unawaited(
        cubit.setWork(expense.copyWith(isWork: isWork), isWork: expense.isWork),
      ),
    );
  }

  void _deleteIncome(BuildContext context, Income income) {
    final cubit = context.read<MoneyCubit>();
    unawaited(cubit.deleteIncome(income));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.incomeDeleted,
      onUndo: () => unawaited(cubit.restoreIncome(income)),
    );
  }

  void _deleteExpense(BuildContext context, Expense expense) {
    final cubit = context.read<MoneyCubit>();
    unawaited(cubit.deleteExpense(expense));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.expenseDeleted,
      onUndo: () => unawaited(cubit.restoreExpense(expense)),
    );
  }

  Future<void> _setRate(BuildContext context) async {
    final cubit = context.read<MoneyCubit>();
    final rate = await showRateSheet(context, initial: cubit.state.month?.rate);
    if (rate == null) return;
    await cubit.setRate(rate);
    if (context.mounted) showDsUndoSnackBar(context, message: MoneyStrings.rateSaved);
  }

  Future<void> _editLimits(BuildContext context) async {
    final cubit = context.read<MoneyCubit>();
    final limits = await showLimitsSheet(
      context,
      current: cubit.state.limits,
      suggested: cubit.state.suggestedLimits,
    );
    if (limits == null) return;
    await cubit.setLimits(limits);
    if (context.mounted) showDsUndoSnackBar(context, message: MoneyStrings.limitsSaved);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final plan = MoneyPlanActions(context.read<MoneyPlanCubit>());
    return Scaffold(
      appBar: AppBar(title: const Text(MoneyStrings.title)),
      body: BlocBuilder<MoneyCubit, MoneyState>(
        builder: (context, state) {
          final month = state.month;
          if (state.status == MoneyStatus.loading || month == null) {
            return const DsLoading();
          }
          final gap = SizedBox(height: ds.space.x3);
          final empty = state.expenses.isEmpty && state.income.isEmpty;
          return RefreshIndicator(
            onRefresh: () => Future.wait([
              context.read<MoneyCubit>().load(),
              context.read<MoneyPlanCubit>().load(),
            ]),
            child: BlocBuilder<MoneyPlanCubit, MoneyPlanState>(
              builder: (context, p) => ListView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.screen,
                  ds.space.x2,
                  ds.space.screen,
                  ds.space.x12 * 2,
                ),
                children: [
                  MonthHero(month: month, onSetRate: () => _setRate(context)),
                  gap,
                  if (p.due.isNotEmpty) ...[
                    DueSubscriptionsCard(
                      due: p.due,
                      onConfirm: (r) => plan.confirmDue(context, r),
                      onSkip: (r) => plan.skipDue(context, r),
                    ),
                    gap,
                  ],
                  if (empty)
                    DsCard(
                      child: DsEmptyState(
                        compact: true,
                        icon: DsIconsDuotone.wallet,
                        message: MoneyStrings.emptyMonth,
                        actionLabel: MoneyStrings.addIncome,
                        onAction: () => _addIncome(context),
                      ),
                    )
                  else ...[
                    RunwayCard(runway: month.runway),
                    gap,
                    CategoryBudgets(
                      items: month.categories,
                      onEditLimits: () => _editLimits(context),
                      eatingOutDays: month.eatingOutDays,
                    ),
                    gap,
                    EnvelopesCard(
                      envelopes: month.envelopes,
                      unsplit: AllocationMath.unsplit(state.income),
                      onEditPercents: () => _editPercents(context),
                    ),
                  ],
                  gap,
                  ReceivablesCard(
                    items: p.receivables,
                    today: Dates.today(),
                    onAdd: () => plan.addReceivable(context),
                    onEdit: (r) => plan.editReceivable(context, r),
                    onPaid: (r) => plan.markPaid(context, r),
                    onDelete: (r) => plan.deleteReceivable(context, r),
                  ),
                  gap,
                  SubscriptionsCard(
                    items: p.recurring,
                    onAdd: () => plan.addRecurring(context),
                    onEdit: (r) => plan.editRecurring(context, r),
                    onDelete: (r) => plan.deleteRecurring(context, r),
                  ),
                  if (!empty) ...[
                    gap,
                    ExpenseList(
                      items: state.expenses,
                      onTap: (e) => _openExpense(context, e),
                      onDelete: (e) => _deleteExpense(context, e),
                    ),
                    gap,
                    IncomeList(
                      items: state.income,
                      onAdd: () => _addIncome(context),
                      onTap: (i) => _splitIncome(context, i),
                      onDelete: (i) => _deleteIncome(context, i),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
