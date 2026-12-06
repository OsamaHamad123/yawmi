import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../today/presentation/today_actions.dart';
import '../../today/presentation/today_cubit.dart';
import '../../today/presentation/widgets/today_format.dart';
import '../domain/quick_entry.dart';
import '../domain/quick_entry_parser.dart';

/// What a typed line would save, in one Arabic line (the sheet's preview
/// chip). Null = nothing understood yet.
String? describeQuickEntry(String text) {
  final entry = QuickEntryParser.parse(text);
  if (entry == null) return null;
  return switch (entry) {
    ExpenseEntry(:final amount, :final currency, :final category) => QuickEntryStrings.expense(
      TodayFormat.money(amount, currency),
      TodayFormat.category(category),
    ),
    QuranEntry(:final pages) => QuickEntryStrings.quran(pages),
    WakeEntry(:final time?) => QuickEntryStrings.wakeAt(
      QuickEntryStrings.clock(time.hour, time.minute),
    ),
    WakeEntry() => QuickEntryStrings.wakeNow,
    SleepEntry(:final time?) => QuickEntryStrings.sleepAt(
      QuickEntryStrings.clock(time.hour, time.minute),
    ),
    SleepEntry() => QuickEntryStrings.sleepNow,
    GymEntry() => QuickEntryStrings.gym,
    PrayerEntry(:final prayers) when prayers.isEmpty => QuickEntryStrings.prayedCurrent,
    PrayerEntry(:final prayers, :final late) =>
      late
          ? QuickEntryStrings.prayedLate(_names(prayers))
          : QuickEntryStrings.prayed(_names(prayers)),
  };
}

String _names(List<Prayer> prayers) => prayers.map(TodayFormat.prayer).join(QuickEntryStrings.and);

/// Saves a typed line through the shared [TodayCubit] (so Today updates at
/// once and the write takes the normal cache + sync path), then shows the
/// usual undo toast. Everything lands on the live day, like the other (+)
/// tiles; a typed bedtime lands on its logical night.
class QuickEntryActions {
  const QuickEntryActions(this.cubit);

  final TodayCubit cubit;

  TodayActions get _today => TodayActions(cubit);

  void _toast(BuildContext context, String message, VoidCallback onUndo) =>
      showDsUndoSnackBar(context, message: message, onUndo: onUndo);

  /// Returns false when [text] means nothing (the caller says so).
  Future<bool> save(BuildContext context, String text) async {
    final entry = QuickEntryParser.parse(text);
    if (entry == null) return false;
    await saveEntry(context, entry);
    return true;
  }

  /// Saves entries read by Claude one after another; the last toast stays
  /// on screen, each with its own undo while it shows.
  Future<void> saveAll(BuildContext context, List<QuickEntry> entries) async {
    for (final entry in entries) {
      if (!context.mounted) return;
      await saveEntry(context, entry);
    }
  }

  Future<void> saveEntry(BuildContext context, QuickEntry entry) async {
    switch (entry) {
      case ExpenseEntry(:final amount, :final currency, :final category, :final note):
        final saved = await cubit.addExpense(
          amount: amount,
          currency: currency,
          category: category,
          note: note,
          on: cubit.liveDate,
        );
        if (saved == null || !context.mounted) return;
        _toast(
          context,
          TodayStrings.expenseSaved(
            TodayFormat.money(saved.amount, saved.currency),
            TodayFormat.category(saved.category),
          ),
          () => unawaited(cubit.deleteExpense(saved.id, known: saved)),
        );
      case QuranEntry(:final pages):
        final on = cubit.liveDate;
        await cubit.addQuran(pages, on: on);
        if (!context.mounted) return;
        _toast(
          context,
          QuickEntryStrings.savedQuran(cubit.dayOn(on).quranPages),
          () => unawaited(cubit.addQuran(-pages, on: on)),
        );
      case WakeEntry(:final time?):
        final on = Dates.dateOnly(cubit.now());
        final before = cubit.dayOn(on).wakeAt;
        await cubit.setWakeRaw(_timeKey(time), on: on);
        if (!context.mounted) return;
        _toast(
          context,
          TodayStrings.wokeAt(QuickEntryStrings.clock(time.hour, time.minute)),
          () => unawaited(cubit.setWakeRaw(before, on: on)),
        );
      case WakeEntry():
        await _today.wakeNow(context);
      case SleepEntry(:final time?):
        final on = QuickEntryParser.sleepDate(time, cubit.now());
        final before = cubit.dayOn(on).sleepAt;
        await cubit.setSleepRaw(_timeKey(time), on: on);
        if (!context.mounted) return;
        _toast(
          context,
          QuickEntryStrings.sleepAt(QuickEntryStrings.clock(time.hour, time.minute)),
          () => unawaited(cubit.setSleepRaw(before, on: on)),
        );
      case SleepEntry():
        await _today.sleepNow(context);
      case GymEntry():
        await _today.logGym(context);
      case PrayerEntry(:final prayers, :final late) when prayers.isEmpty && !late:
        await _today.logPrayer(context);
      case PrayerEntry(:final prayers, :final late):
        await _prayers(context, prayers.isEmpty ? [null] : prayers, late: late);
    }
  }

  /// Logs each prayer on the date its latest window belongs to (Isha at
  /// 00:30 → yesterday); one toast, one undo for all of them.
  Future<void> _prayers(BuildContext context, List<Prayer?> prayers, {required bool late}) async {
    final written = <(Prayer, DateTime)>[];
    final named = <Prayer>[];
    for (final p in prayers) {
      final r = await cubit.logPrayerNow(p);
      final w = r.window;
      named.add(w.prayer);
      if (late || !r.alreadyLogged) {
        if (late) await cubit.setPrayer(w.prayer, done: true, late: true, on: w.date);
        if (!r.alreadyLogged) written.add((w.prayer, w.date));
      }
    }
    if (!context.mounted) return;
    final names = _names(named);
    _toast(
      context,
      written.isEmpty ? TodayStrings.alreadyLogged(names) : QuickEntryStrings.savedPrayers(names),
      () {
        for (final (p, on) in written) {
          unawaited(cubit.setPrayer(p, done: false, on: on));
        }
      },
    );
  }

  static String _timeKey(EntryTime t) => Dates.timeKey(DateTime(2000, 1, 1, t.hour, t.minute));
}
