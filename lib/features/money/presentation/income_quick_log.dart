import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/quick_log.dart';
import '../data/allocation_settings_store.dart';
import '../domain/allocation.dart';
import '../domain/money_repository.dart';
import 'money_cubit.dart';
import 'widgets/add_income_sheet.dart';
import 'widgets/allocation_sheet.dart';
import 'widgets/money_format.dart';

/// The (+) sheet's "دخل" handler. [context] is the shell's, which has no
/// MoneyCubit above it, so this talks to the repository directly. The Money
/// tab picks the new row up through its local-changes stream.
Future<void> openIncomeQuickLog(BuildContext context, QuickLogRequest request) async {
  final draft = await showAddIncomeSheet(context);
  if (draft == null) return;
  final repo = sl<MoneyRepository>();
  final income = MoneyCubit.buildIncome(
    userId: repo.userId,
    amount: draft.amount,
    currency: draft.currency,
    source: draft.source,
    date: draft.date,
    note: draft.note,
  );
  await repo.addIncome(income);
  if (!context.mounted) return;
  // J4: same split suggestion as on the Money tab.
  var split = false;
  final settings = sl<AllocationSettingsStore>().read();
  if (!settings.isOff) {
    final choice = await showAllocationSheet(
      context,
      income: income,
      settings: settings,
    );
    if (choice is AllocationConfirmed) {
      await repo.setAllocation(income, AllocationMath.toJson(choice.parts));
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
    onUndo: () => unawaited(repo.deleteIncome(income.id)),
  );
}
