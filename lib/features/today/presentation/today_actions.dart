import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/design_system_strings.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/expense.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'ritual/ritual_cubit.dart';
import 'ritual/shutdown_sheet.dart';
import 'sheets/counter_sheet.dart';
import 'sheets/day_mode_sheet.dart';
import 'sheets/english_checks_sheet.dart';
import 'sheets/expense_sheet.dart';
import 'sheets/main_task_sheet.dart';
import 'sheets/prayer_sheet.dart';
import 'sheets/time_sheet.dart';
import 'today_cubit.dart';
import 'widgets/today_format.dart';

/// The nightly catch-up as the evening ritual sees it.
typedef CatchUpHook = ({
  bool Function(TodayCubit cubit) pending,
  Future<void> Function(BuildContext context) open,
});

/// "Log it, say so, offer undo": the one place that turns a log action into
/// cubit calls + an undo toast. Used by the Today page (NowCard, tiles) and
/// by the shell's quick-log handlers, so both behave the same.
///
/// [context] must have a ScaffoldMessenger (the page's or the shell's).
class TodayActions {
  const TodayActions(this.cubit);

  final TodayCubit cubit;

  /// Set by the catch-up feature at DI time (it depends on Today, not the
  /// other way round): whether anything is unlogged, and how to open it.
  static CatchUpHook? catchUp;

  void _toast(
    BuildContext context,
    String message, {
    VoidCallback? onUndo,
    String undoLabel = DsStrings.undo,
  }) {
    showDsUndoSnackBar(context, message: message, onUndo: onUndo, undoLabel: undoLabel);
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

  /// Tap on a prayer pill. Unlogs a logged prayer; logs an open one on
  /// time. A catch-up (its window already closed) gets a toast whose action
  /// is "كانت متأخرة؟" instead of undo, so on-time stays the honest default.
  Future<void> tapPrayer(BuildContext context, Prayer prayer) async {
    final on = cubit.state.date;
    final wasLogged = cubit.state.logged(prayer);
    final catchUp = !wasLogged && cubit.isCatchUp(prayer, on: on);
    await cubit.setPrayer(prayer, done: !wasLogged, on: on);
    if (!catchUp || !context.mounted) return;
    final name = TodayFormat.prayer(prayer);
    _toast(
      context,
      TodayStrings.loggedPrayerOnTime(name),
      onUndo: () => unawaited(cubit.setPrayer(prayer, done: true, late: true, on: on)),
      undoLabel: TodayStrings.markLate,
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

  /// The Quran tile tap: adds the usual session size. When that is more
  /// than one page, the toast offers "+١ بس" (keep just one page).
  Future<void> tapQuran(BuildContext context) async {
    final on = cubit.state.date;
    final step = await cubit.incrementQuran();
    if (step <= 1 || !context.mounted) return;
    _toast(
      context,
      TodayStrings.quranAdded(step, cubit.dayOn(on).quranPages),
      onUndo: () => unawaited(cubit.addQuran(1 - step, on: on)),
      undoLabel: TodayStrings.quranJustOne,
    );
  }

  /// The day-mode chip: pick normal / light / travel / sick / off for the
  /// date on screen.
  Future<void> pickDayMode(BuildContext context) async {
    final on = cubit.state.date;
    final picked = await showDayModeSheet(context, current: cubit.state.dayMode);
    if (picked == null) return;
    await cubit.setDayMode(picked, on: on);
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

  /// K2 checks sheet; ticks on [on] (default: the date on screen).
  Future<void> openEnglish(BuildContext context, {DateTime? on}) =>
      showEnglishChecksSheet(context, cubit, on: on);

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

  /// Confirms a detected wake time (the NowCard's "صحيت الساعة X؟").
  Future<void> wakeAt(BuildContext context, DateTime at) async {
    final on = Dates.dateOnly(at);
    final before = cubit.dayOn(on).wakeAt;
    await cubit.setWakeRaw(Dates.timeKey(at), on: on);
    if (!context.mounted) return;
    _toast(
      context,
      TodayStrings.wokeAt(TodayFormat.shortTime(at)),
      onUndo: () => unawaited(cubit.setWakeRaw(before, on: on)),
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

  // ------------------------------------------------------------ day ritual

  /// The evening ritual (E2): today's main task done? → tomorrow's main
  /// task → energy. Always about the logical "now" day, whatever is on
  /// screen (it is also opened from the 21:30 notification).
  ///
  /// With [offerCatchUp] (and the catch-up feature wired via [catchUp]) the
  /// sheet offers the nightly catch-up first when something is unlogged.
  Future<void> openShutdown(BuildContext context, {bool offerCatchUp = true}) async {
    final day = cubit.ritualDate;
    final tomorrowDate = Dates.addDays(day, 1);
    final today = cubit.dayOn(day);
    final hook = catchUp;
    final ritual = RitualCubit(
      onFinish: cubit.completeShutdown,
      todayTask: today.mainTask,
      todayDone: today.mainTaskDone,
      tomorrowTask: cubit.dayOn(tomorrowDate).mainTask,
      energy: today.energy,
      note: today.note,
      ideas: cubit.mainTaskIdeas(tomorrowDate),
      offerCatchUp: offerCatchUp && hook != null && hook.pending(cubit),
    );
    final saved = await showShutdownSheet(context, ritual);
    if (ritual.catchUpRequested && hook != null && context.mounted) {
      return hook.open(context);
    }
    if (saved == null || !context.mounted) return;
    final task = saved.tomorrowTask;
    _toast(context, task == null ? RitualStrings.savedNoTask : RitualStrings.savedTomorrow(task));
  }

  Future<void> skipShutdown() => cubit.skipShutdown();

  /// Write / pick / clear the main task of the date on screen (B7).
  Future<void> openMainTask(BuildContext context) async {
    final date = cubit.state.date;
    final edit = await showMainTaskSheet(
      context,
      current: cubit.state.day.mainTask,
      ideas: cubit.mainTaskIdeas(date),
    );
    if (edit == null) return;
    await cubit.setMainTask(edit.task, on: date);
  }

  Future<void> toggleMainTask(BuildContext context) async {
    final date = cubit.state.date;
    final done = !cubit.state.day.mainTaskDone;
    await cubit.setMainTaskDone(done: done, on: date);
    if (!done || !context.mounted) return;
    _toast(
      context,
      RitualStrings.mainTaskDoneToast,
      onUndo: () => unawaited(cubit.setMainTaskDone(done: false, on: date)),
    );
  }

  Future<void> openCounter(BuildContext context, CounterKind kind) =>
      showCounterSheet(context, cubit, kind);

  Future<void> openTime(BuildContext context, {required bool sleep}) =>
      showTimeSheet(context, cubit, sleep: sleep);

  Future<void> openPrayer(BuildContext context, Prayer prayer) =>
      showPrayerSheet(context, cubit, prayer);
}
