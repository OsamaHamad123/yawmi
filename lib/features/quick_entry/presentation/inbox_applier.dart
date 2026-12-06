import 'package:flutter/foundation.dart';

import '../../../core/utils/dates.dart';
import '../../today/presentation/today_cubit.dart';
import '../domain/entry_inbox.dart';
import '../domain/quick_entry.dart';
import '../domain/quick_entry_parser.dart';

/// Applies lines Claude has read (the [EntryInbox]) through [TodayCubit],
/// so they take the normal cache + sync path and Today updates at once.
/// Each line lands on the day it was typed, not the day it was processed.
///
/// Run on app start and on resume; overlapping runs are ignored.
class InboxApplier {
  InboxApplier(this._cubit, this._inbox);

  final TodayCubit Function() _cubit;
  final EntryInbox _inbox;
  bool _running = false;

  /// Returns how many log actions were saved.
  Future<int> run() async {
    if (_running) return 0;
    _running = true;
    try {
      final lines = await _inbox.processed();
      if (lines.isEmpty) return 0;
      final cubit = _cubit()..ensureLoaded();
      var saved = 0;
      for (final line in lines) {
        for (final e in line.entries) {
          if (await apply(cubit, line, e)) saved++;
        }
        // Marked line by line, right after its writes (which are local and
        // queued for sync): a crash in between can repeat one line at most.
        await _inbox.markApplied([line.id]);
      }
      return saved;
    } catch (e) {
      debugPrint('entry inbox: $e');
      return 0;
    } finally {
      _running = false;
    }
  }

  @visibleForTesting
  static Future<bool> apply(TodayCubit cubit, InboxLine line, QuickEntry e) async {
    final at = line.typedAt;
    final day = Dates.logicalDate(at);
    switch (e) {
      case ExpenseEntry(:final amount, :final currency, :final category, :final note):
        await cubit.addExpense(
          amount: amount,
          currency: currency,
          category: category,
          note: note,
          on: day,
        );
      case QuranEntry(:final pages):
        await cubit.addQuran(pages, on: day);
      case WakeEntry(:final time):
        final t = time ?? EntryTime(at.hour, at.minute);
        await cubit.setWakeRaw(_key(t), on: Dates.dateOnly(at));
      case SleepEntry(:final time):
        final t = time ?? EntryTime(at.hour, at.minute);
        await cubit.setSleepRaw(_key(t), on: QuickEntryParser.sleepDate(t, at));
      case GymEntry():
        await cubit.setGym(done: true, on: day);
      case PrayerEntry(:final prayers, :final late) when prayers.isEmpty:
        final due = line.duePrayer;
        if (due == null) return false;
        await cubit.setPrayer(due, done: true, late: late, on: line.dueDate ?? day);
      case PrayerEntry(:final prayers, :final late):
        for (final p in prayers) {
          await cubit.setPrayer(p, done: true, late: late, on: day);
        }
    }
    return true;
  }

  static String _key(EntryTime t) => Dates.timeKey(DateTime(2000, 1, 1, t.hour, t.minute));
}
