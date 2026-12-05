import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import 'money_cubit.dart';
import 'money_state.dart';
import 'widgets/add_income_sheet.dart';
import 'widgets/category_budgets.dart';
import 'widgets/limits_sheet.dart';
import 'widgets/money_format.dart';
import 'widgets/month_hero.dart';
import 'widgets/rate_sheet.dart';
import 'widgets/runway_card.dart';
import 'widgets/transaction_lists.dart';

/// "الفلوس": this month at a glance (UX §4.8). There is no FAB here on
/// purpose: the shell's (+) already logs expenses and income, and a second
/// add button was one of the v1 complaints (UX §1.5).
class MoneyPage extends StatelessWidget {
  const MoneyPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<MoneyCubit>()..load(),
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
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.incomeSaved(MoneyFormat.amount(income.amount, income.currency)),
      onUndo: () => unawaited(cubit.deleteIncome(income)),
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
            onRefresh: context.read<MoneyCubit>().load,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.screen, ds.space.x2, ds.space.screen, ds.space.x12 * 2,
              ),
              children: [
                MonthHero(month: month, onSetRate: () => _setRate(context)),
                gap,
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
                  ),
                  gap,
                  ExpenseList(
                    items: state.expenses,
                    onDelete: (e) => _deleteExpense(context, e),
                  ),
                  gap,
                  IncomeList(
                    items: state.income,
                    onAdd: () => _addIncome(context),
                    onDelete: (i) => _deleteIncome(context, i),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
