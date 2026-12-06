import '../../../core/utils/dates.dart';
import '../../stats/domain/habit_score.dart';
import 'custom_habit.dart';

/// "x of y" over the last 7 days: [due] = days the habit was scheduled.
typedef HabitTally = ({int done, int due});

/// Pure stats of one custom habit (unit-tested): x/7 and the same "never
/// miss twice" strength the built-in habits get (D1, [HabitScore]).
/// Days outside the habit's weekdays are skipped: not done, not missed.
abstract final class HabitWeek {
  /// Done days of [habit] among its due days in the last 7 (ending [today]).
  static HabitTally lastSeven(CustomHabit habit, Iterable<HabitCheck> checks, DateTime today) {
    final done = doneKeys(habit, checks);
    final end = Dates.dateOnly(today);
    var due = 0;
    var hits = 0;
    for (var d = Dates.addDays(end, -6); !d.isAfter(end); d = Dates.addDays(d, 1)) {
      if (!habit.dueOn(d)) continue;
      due++;
      if (done.contains(Dates.key(d))) hits++;
    }
    return (done: hits, due: due);
  }

  /// Date keys on which [habit] counts as done ([CustomHabit.isDone]).
  static Set<String> doneKeys(CustomHabit habit, Iterable<HabitCheck> checks) => {
    for (final c in checks)
      if (c.habitId == habit.id && habit.isDone(c)) Dates.key(c.date),
  };

  /// One flag per DUE day from the habit's start (its creation day, or an
  /// earlier check, e.g. after a restore) to [today], oldest first.
  static List<bool> flags(CustomHabit habit, Iterable<HabitCheck> checks, DateTime today) {
    final done = doneKeys(habit, checks);
    final end = Dates.dateOnly(today);
    var start = Dates.dateOnly(habit.createdAt.toLocal());
    for (final key in done) {
      final d = Dates.parse(key);
      if (d.isBefore(start)) start = d;
    }
    if (start.isAfter(end)) return const [];
    return [
      for (var d = start; !d.isAfter(end); d = Dates.addDays(d, 1))
        if (habit.dueOn(d)) done.contains(Dates.key(d)),
    ];
  }

  static HabitStrength strength(CustomHabit habit, Iterable<HabitCheck> checks, DateTime today) {
    final days = flags(habit, checks, today);
    // [HabitScore] reads the last flag as "today, maybe unfinished". On an
    // off day that would forgive the last due day: add a neutral today.
    return HabitScore.compute(habit.dueOn(today) ? days : [...days, false]);
  }
}
