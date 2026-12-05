import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/receivable.dart';
import '../domain/recurring_expense.dart';
import 'money_plan_cubit.dart';
import 'widgets/receivable_sheet.dart';
import 'widgets/recurring_sheet.dart';

/// The Money page's receivable / subscription flows: sheet → cubit → undo
/// toast. Kept out of the page so it stays a layout.
class MoneyPlanActions {
  MoneyPlanActions(this.cubit);

  final MoneyPlanCubit cubit;

  // ------------------------------------------------------------ receivables

  Future<void> addReceivable(BuildContext context) async {
    final d = await showReceivableSheet(context);
    if (d == null) return;
    final r = MoneyPlanCubit.newReceivable(
      userId: cubit.userId,
      amount: d.amount,
      currency: d.currency,
      fromWhom: d.fromWhom,
      expectedOn: d.expectedOn,
      note: d.note,
    ).copyWith(lastFollowUpOn: d.lastFollowUpOn);
    await cubit.saveReceivable(r);
    if (context.mounted) {
      showDsUndoSnackBar(
        context,
        message: MoneyStrings.receivableSaved,
        onUndo: () => unawaited(cubit.deleteReceivable(r)),
      );
    }
  }

  Future<void> editReceivable(BuildContext context, Receivable r) async {
    final d = await showReceivableSheet(context, existing: r);
    if (d == null) return;
    await cubit.saveReceivable(
      r.copyWith(
        amount: d.amount,
        currency: d.currency,
        fromWhom: d.fromWhom,
        expectedOn: d.expectedOn,
        lastFollowUpOn: d.lastFollowUpOn,
        note: d.note,
      ),
    );
    if (context.mounted) {
      showDsUndoSnackBar(
        context,
        message: MoneyStrings.receivableSaved,
        onUndo: () => unawaited(cubit.saveReceivable(r)),
      );
    }
  }

  void markPaid(BuildContext context, Receivable r) {
    unawaited(cubit.markPaid(r));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.receivablePaid(r.fromWhom),
      onUndo: () => unawaited(cubit.saveReceivable(r)),
    );
  }

  void deleteReceivable(BuildContext context, Receivable r) {
    unawaited(cubit.deleteReceivable(r));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.receivableDeleted,
      onUndo: () => unawaited(cubit.saveReceivable(r)),
    );
  }

  // ---------------------------------------------------------- subscriptions

  Future<void> addRecurring(BuildContext context) async {
    final d = await showRecurringSheet(context);
    if (d == null) return;
    final r = MoneyPlanCubit.newRecurring(
      userId: cubit.userId,
      name: d.name,
      amount: d.amount,
      currency: d.currency,
      category: d.category,
      dayOfMonth: d.dayOfMonth,
      isWork: d.isWork,
    );
    await cubit.saveRecurring(r);
    if (context.mounted) {
      showDsUndoSnackBar(
        context,
        message: MoneyStrings.subSaved,
        onUndo: () => unawaited(cubit.deleteRecurring(r)),
      );
    }
  }

  Future<void> editRecurring(BuildContext context, RecurringExpense r) async {
    final d = await showRecurringSheet(context, existing: r);
    if (d == null) return;
    await cubit.saveRecurring(
      r.copyWith(
        name: d.name,
        amount: d.amount,
        currency: d.currency,
        category: d.category,
        dayOfMonth: d.dayOfMonth,
        isWork: d.isWork,
      ),
    );
    if (context.mounted) {
      showDsUndoSnackBar(
        context,
        message: MoneyStrings.subSaved,
        onUndo: () => unawaited(cubit.saveRecurring(r)),
      );
    }
  }

  void deleteRecurring(BuildContext context, RecurringExpense r) {
    unawaited(cubit.deleteRecurring(r));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.subDeleted,
      onUndo: () => unawaited(cubit.saveRecurring(r)),
    );
  }

  Future<void> confirmDue(BuildContext context, RecurringExpense r) async {
    final done = await cubit.confirmDue(r);
    if (!context.mounted) return;
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.subLogged(r.name),
      onUndo: () => unawaited(cubit.undoConfirm(done.expense, done.previous)),
    );
  }

  void skipDue(BuildContext context, RecurringExpense r) {
    unawaited(cubit.skipDue(r));
    showDsUndoSnackBar(
      context,
      message: MoneyStrings.subSkipped,
      onUndo: () => unawaited(cubit.saveRecurring(r)),
    );
  }
}
