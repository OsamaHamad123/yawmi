import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/expense.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'sheets/counter_sheet.dart';
import 'sheets/expense_sheet.dart';
import 'sheets/prayer_sheet.dart';
import 'sheets/time_sheet.dart';
import 'today_cubit.dart';
import 'widgets/today_format.dart';

/// "Log it, say so, offer undo": the one place that turns a log action into
/// cubit calls + an undo toast. Used by the Today page (NowCard, tiles) and
/// by the shell's quick-log handlers, so both behave the same.
///
/// [context] must have a ScaffoldMessenger (the page's or the shell's).
class TodayActions {
  const TodayActions(this.cubit);

  final TodayCubit cubit;

  void _toast(BuildContext context, String message, {VoidCallback? onUndo}) {
    showDsUndoSnackBar(context, message: message, onUndo: onUndo);
  }

  /// [prayer] null = the prayer whose time is in now.
  Future<void> logPrayer(BuildContext context, [Prayer? prayer]) async {
    final r = await cubit.logPrayerNow(prayer);
    final name = TodayFormat.prayer(r.window.prayer);
    if (!context.mounted) return;
    if (r.alreadyLogged) return _toast(context, TodayStrings.alreadyLogged(name));
    if (cubit.dayOn(r.window.date).prayersDone == 5) {
      DsHaptics.success();
    }
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.loggedPrayer(name),
      onUndo: () => unawaited(cubit.setPrayer(r.window.prayer, done: false, on: r.window.date)),
    );
  }

  Future<void> addQuran(BuildContext context) async {
    final on = cubit.liveDate;
    await cubit.addQuran(1, on: on);
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.quranNow(cubit.dayOn(on).quranPages),
      onUndo: () => unawaited(cubit.addQuran(-1, on: on)),
    );
  }

  Future<void> addFocus(BuildContext context) async {
    final on = cubit.liveDate;
    await cubit.addFocus(1, on: on);
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.focusNow(cubit.dayOn(on).focusSessions),
      onUndo: () => unawaited(cubit.addFocus(-1, on: on)),
    );
  }

  Future<void> addEnglish(BuildContext context) async {
    final on = cubit.liveDate;
    await cubit.addEnglish(TodayCubit.englishStep, on: on);
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.englishNow(cubit.dayOn(on).englishMinutes),
      onUndo: () => unawaited(cubit.addEnglish(-TodayCubit.englishStep, on: on)),
    );
  }

  Future<void> logGym(BuildContext context) async {
    final on = cubit.liveDate;
    if (cubit.dayOn(on).gym) return _toast(context, TodayStrings.gymAlready);
    await cubit.setGym(done: true, on: on);
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.gymLogged,
      onUndo: () => unawaited(cubit.setGym(done: false, on: on)),
    );
  }

  Future<void> sleepNow(BuildContext context) async {
    final before = cubit.dayOn(Dates.logicalDate(cubit.now())).sleepAt;
    final target = await cubit.sleepNow();
    final onScreen = Dates.key(target) == Dates.key(cubit.state.date);
    if (!context.mounted) return;
    _toast(
      context,
      onScreen ? TodayStrings.goodnight : TodayStrings.sleepSavedOnYesterday,
      onUndo: () => unawaited(cubit.setSleepRaw(before, on: target)),
    );
  }

  Future<void> wakeNow(BuildContext context) async {
    final before = cubit.dayOn(Dates.dateOnly(cubit.now())).wakeAt;
    final target = await cubit.wakeNow();
    final time = TodayFormat.clock(cubit.dayOn(target).wakeAt) ?? '';
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.wokeAt(time),
      onUndo: () => unawaited(cubit.setWakeRaw(before, on: target)),
    );
  }

  /// Expense sheet; saves on [on] (default: the date on screen).
  Future<void> openExpense(BuildContext context, {DateTime? on}) async {
    final saved = await showExpenseSheet(
      context,
      onSave: (d) => cubit.addExpense(
        amount: d.amount,
        currency: d.currency,
        category: d.category,
        note: d.note,
        on: on,
      ),
    );
    if (saved == null || !context.mounted) return;
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.expenseSaved(
        TodayFormat.money(saved.amount, saved.currency),
        TodayFormat.category(saved.category),
      ),
      onUndo: () => unawaited(cubit.deleteExpense(saved.id, known: saved)),
    );
  }

  Future<void> deleteExpense(BuildContext context, Expense e) async {
    final removed = await cubit.deleteExpense(e.id);
    if (removed == null) return;
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.expenseDeleted,
      onUndo: () => unawaited(cubit.restoreExpense(removed)),
    );
  }

  Future<void> openCounter(BuildContext context, CounterKind kind) =>
      showCounterSheet(context, cubit, kind);

  Future<void> openTime(BuildContext context, {required bool sleep}) =>
      showTimeSheet(context, cubit, sleep: sleep);

  Future<void> openPrayer(BuildContext context, Prayer prayer) =>
      showPrayerSheet(context, cubit, prayer);
}
