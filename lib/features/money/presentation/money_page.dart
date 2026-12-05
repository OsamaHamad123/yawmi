import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/income.dart';
import '../../../core/widgets/state_views.dart';
import 'money_cubit.dart';
import 'money_state.dart';
import 'widgets/add_income_sheet.dart';
import 'widgets/category_bars.dart';
import 'widgets/income_list.dart';
import 'widgets/salary_card.dart';
import 'widgets/totals_card.dart';

class MoneyPage extends StatelessWidget {
  const MoneyPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<MoneyCubit>()..load(),
        child: const _MoneyView(),
      );
}

class _MoneyView extends StatelessWidget {
  const _MoneyView();

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<MoneyCubit>();
    final draft = await showAddIncomeSheet(context);
    if (draft == null) return;
    await cubit.addIncome(
      amount: draft.amount,
      currency: draft.currency,
      source: draft.source,
      date: draft.date,
      note: draft.note,
    );
  }

  void _delete(BuildContext context, Income income) {
    final cubit = context.read<MoneyCubit>();
    unawaited(cubit.deleteIncome(income));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text(MoneyStrings.incomeDeleted),
        action: SnackBarAction(
          label: S.undo,
          onPressed: () => unawaited(cubit.restoreIncome(income)),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(MoneyStrings.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(MoneyStrings.addIncome),
      ),
      body: BlocBuilder<MoneyCubit, MoneyState>(
        builder: (context, state) {
          final overview = state.overview;
          if (state.status == MoneyStatus.loading || overview == null) {
            return const LoadingView();
          }
          return RefreshIndicator(
            onRefresh: () => context.read<MoneyCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                TotalsCard(overview: overview),
                const SizedBox(height: 12),
                SalaryCard(overview: overview),
                const SizedBox(height: 12),
                CategoryBars(items: overview.byCategory),
                const SizedBox(height: 12),
                IncomeList(
                  items: state.income,
                  onAdd: () => _add(context),
                  onDelete: (i) => _delete(context, i),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
