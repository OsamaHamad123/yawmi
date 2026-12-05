import '../../../core/utils/dates.dart';
import '../../stats/domain/habit_score.dart';
import 'custom_habit.dart';

/// Pure stats of one custom habit (unit-tested): x/7 and the same "never
/// miss twice" strength the built-in habits get (D1, [HabitScore]).
abstract final class HabitWeek {
  /// Days of the last 7 (ending [today]) on which [habitId] was done.
  static int lastSevenDays(Iterable<HabitCheck> checks, String habitId, DateTime today) {
    final end = Dates.dateOnly(today);
    final start = Dates.addDays(end, -6);
    return checks
        .where((c) => c.habitId == habitId && !c.date.isBefore(start) && !c.date.isAfter(end))
        .map((c) => Dates.key(c.date))
        .toSet()
        .length;
  }

  /// One flag per day from the habit's start (its creation day, or an
  /// earlier check, e.g. after a restore) to [today], oldest first.
  static List<bool> flags(CustomHabit habit, Iterable<HabitCheck> checks, DateTime today) {
    final done = {
      for (final c in checks)
        if (c.habitId == habit.id) Dates.key(c.date),
    };
    final end = Dates.dateOnly(today);
    var start = Dates.dateOnly(habit.createdAt.toLocal());
    for (final key in done) {
      final d = Dates.parse(key);
      if (d.isBefore(start)) start = d;
    }
    if (start.isAfter(end)) return const [];
    return [
      for (var d = start; !d.isAfter(end); d = Dates.addDays(d, 1)) done.contains(Dates.key(d)),
    ];
  }

  static HabitStrength strength(CustomHabit habit, Iterable<HabitCheck> checks, DateTime today) =>
      HabitScore.compute(flags(habit, checks, today));
}
