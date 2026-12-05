import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';

/// The gentle replacement for "streak resets to 0" (02-features D1):
/// a habit strength that rises with every done day and fades slowly,
/// plus a chain where **one** missed day is forgiven and only **two in a
/// row** break it ("never miss twice").
class HabitStrength extends Equatable {
  const HabitStrength({
    required this.score,
    required this.chain,
    required this.missedLastDay,
    required this.trackedDays,
  });

  static const empty = HabitStrength(score: 0, chain: 0, missedLastDay: false, trackedDays: 0);

  /// 0..100.
  final int score;

  /// Done days in the current chain (single gaps skipped, not counted).
  final int chain;

  /// The last finished day was missed: today decides ("ما تفوّت مرتين").
  final bool missedLastDay;

  /// How many days were evaluated (0 = nothing to say yet).
  final int trackedDays;

  bool get hasData => trackedDays > 0;

  @override
  List<Object?> get props => [score, chain, missedLastDay, trackedDays];
}

/// Pure scoring rules, unit-tested in `habit_score_test.dart`.
abstract final class HabitScore {
  /// Share of the remaining gap closed by a done day.
  static const gain = 0.15;

  /// Kept after the first missed day in a row (a slip, barely hurts).
  static const firstMissKeep = 0.95;

  /// Kept after each further missed day in a row (a real drop).
  static const repeatMissKeep = 0.75;

  /// [days] = one flag per day, oldest first, the last one being today.
  /// Today counts only if done: an unfinished day is not a miss yet.
  static HabitStrength compute(List<bool> days) {
    final finished = days.isNotEmpty && !days.last ? days.sublist(0, days.length - 1) : days;
    if (finished.isEmpty) return HabitStrength.empty;

    var s = 0.0;
    var misses = 0;
    for (final done in finished) {
      if (done) {
        s += (1 - s) * gain;
        misses = 0;
      } else {
        misses++;
        s *= misses == 1 ? firstMissKeep : repeatMissKeep;
      }
    }

    // Chain: walk back from the newest day; a lone miss is skipped, two
    // misses in a row end it.
    var chain = 0;
    for (var i = finished.length - 1; i >= 0; i--) {
      if (finished[i]) {
        chain++;
      } else if (i > 0 && finished[i - 1]) {
        continue; // single gap: forgiven
      } else {
        break;
      }
    }

    return HabitStrength(
      score: (s * 100).round(),
      chain: chain,
      missedLastDay: !finished.last,
      trackedDays: finished.length,
    );
  }

  /// Flags for [done] from the first day anything was logged up to
  /// [today] (days before the user started are not "misses").
  static List<bool> flags(
    Iterable<DayLog> days, {
    required DateTime today,
    required bool Function(DayLog) done,
  }) {
    final byKey = {for (final d in days) Dates.key(d.date): d};
    final touched = days.where((d) => !d.isUntouched).map((d) => Dates.dateOnly(d.date)).toList()
      ..sort();
    if (touched.isEmpty) return const [];
    final end = Dates.dateOnly(today);
    final out = <bool>[];
    for (var d = touched.first; !d.isAfter(end); d = Dates.addDays(d, 1)) {
      final log = byKey[Dates.key(d)];
      out.add(log != null && done(log));
    }
    return out;
  }
}
