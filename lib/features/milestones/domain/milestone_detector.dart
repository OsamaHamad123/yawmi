import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';

/// The quiet celebrations (02-features D2). The enum name is the id kept
/// on the device ("seen"), so never rename a value.
enum MilestoneId {
  /// 7 days in a row with Fajr logged.
  fajrWeek,

  /// 7 days in a row with all five prayers.
  prayersWeek,

  /// 30 days (not necessarily in a row) with at least one Quran page.
  quran30,

  /// A Sunday-to-Saturday week that reached the gym target.
  gymWeek,

  /// 7 gym days in a row (rare on purpose: rest days are fine).
  gymChain7,

  /// A finished calendar month with expenses logged on most of its days.
  moneyMonth,

  /// 30 days on which anything at all was logged.
  logged30,
}

/// A milestone and the day it was first reached.
class ReachedMilestone extends Equatable {
  const ReachedMilestone(this.id, this.reachedOn);

  final MilestoneId id;
  final DateTime reachedOn;

  @override
  List<Object?> get props => [id, reachedOn];
}

/// Pure detection over cached data: no Flutter, no IO, no clock.
abstract final class MilestoneDetector {
  static const chainLength = 7;
  static const countTarget = 30;

  /// Distinct days with an expense a finished month needs to count as
  /// "logged the whole month" (a few quiet days are normal).
  static const moneyDaysPerMonth = 20;

  /// Every milestone reached in the data, oldest first. [today] counts
  /// (a milestone completed today shows today); later dates are ignored.
  static List<ReachedMilestone> detect({
    required Iterable<DayLog> days,
    required Iterable<DateTime> expenseDates,
    required DateTime today,
    int gymTarget = 3,
  }) {
    final end = Dates.dateOnly(today);
    final sorted = days.where((d) => !Dates.dateOnly(d.date).isAfter(end)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final out = <ReachedMilestone>[
      ?_chain(MilestoneId.fajrWeek, sorted, (d) => d.fajr),
      ?_chain(MilestoneId.prayersWeek, sorted, (d) => d.prayersDone == 5),
      ?_chain(MilestoneId.gymChain7, sorted, (d) => d.gym),
      ?_count(MilestoneId.quran30, sorted, (d) => d.quranPages > 0),
      ?_count(MilestoneId.logged30, sorted, (d) => !d.isUntouched),
      ?_gymWeek(sorted, gymTarget),
      ?_moneyMonth(expenseDates, end),
    ]..sort((a, b) => a.reachedOn.compareTo(b.reachedOn));
    return out;
  }

  /// First day that completes [chainLength] consecutive days of [ok].
  static ReachedMilestone? _chain(MilestoneId id, List<DayLog> sorted, bool Function(DayLog) ok) {
    var run = 0;
    DateTime? previous;
    for (final d in sorted) {
      final date = Dates.dateOnly(d.date);
      if (!ok(d)) {
        run = 0;
        previous = null;
        continue;
      }
      final consecutive = previous != null && Dates.addDays(previous, 1) == date;
      run = consecutive ? run + 1 : 1;
      previous = date;
      if (run >= chainLength) return ReachedMilestone(id, date);
    }
    return null;
  }

  /// The [countTarget]-th day of [ok].
  static ReachedMilestone? _count(MilestoneId id, List<DayLog> sorted, bool Function(DayLog) ok) {
    var n = 0;
    for (final d in sorted) {
      if (ok(d) && ++n >= countTarget) return ReachedMilestone(id, Dates.dateOnly(d.date));
    }
    return null;
  }

  /// First Sunday-based week whose gym days reach [target].
  static ReachedMilestone? _gymWeek(List<DayLog> sorted, int target) {
    if (target <= 0) return null;
    final perWeek = <DateTime, int>{};
    for (final d in sorted) {
      if (!d.gym) continue;
      final date = Dates.dateOnly(d.date);
      // DateTime.sunday == 7 → 7 % 7 == 0: Sunday starts the week.
      final week = Dates.addDays(date, -(date.weekday % 7));
      final n = perWeek[week] = (perWeek[week] ?? 0) + 1;
      if (n >= target) return ReachedMilestone(MilestoneId.gymWeek, date);
    }
    return null;
  }

  /// First finished calendar month with expenses on [moneyDaysPerMonth]
  /// distinct days; reached on that month's last day.
  static ReachedMilestone? _moneyMonth(Iterable<DateTime> expenseDates, DateTime today) {
    final perMonth = <DateTime, Set<int>>{};
    for (final e in expenseDates) {
      final d = Dates.dateOnly(e);
      perMonth.putIfAbsent(DateTime(d.year, d.month), () => {}).add(d.day);
    }
    final months = perMonth.keys.toList()..sort();
    for (final m in months) {
      final last = DateTime(m.year, m.month + 1, 0);
      if (!last.isBefore(today)) continue; // month not finished yet
      if (perMonth[m]!.length >= moneyDaysPerMonth) {
        return ReachedMilestone(MilestoneId.moneyMonth, last);
      }
    }
    return null;
  }
}
