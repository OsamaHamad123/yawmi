import '../../week/domain/week_log_stats.dart';

/// "Did this night go to bed on target?", shared by the monthly review
/// numbers, the insights and the year heatmap so all three agree.
///
/// On target = asleep no later than the target bedtime + [grace] (the
/// health plan's ±30 min band, redesign G2). Bedtimes are compared on the
/// night axis of [WeekLogStats.bedtimeMinutes] (01:00 → 25:00).
class SleepTarget {
  const SleepTarget(this.clockMinutes);

  /// Target bedtime, minutes after midnight (0..1439), as onboarding
  /// stores it (23:00 = 1380).
  final int clockMinutes;

  static const grace = 30;

  /// Target on the night axis.
  int get nightMinutes => clockMinutes < 12 * 60 ? clockMinutes + 24 * 60 : clockMinutes;

  /// Null when [sleepAt] is not logged.
  bool? onTarget(String? sleepAt) {
    final m = WeekLogStats.bedtimeMinutes(sleepAt);
    return m == null ? null : m <= nightMinutes + grace;
  }
}

/// The personal targets picked in onboarding, as the metrics need them.
/// Features read them through a `PersonalTargets Function()` so tests (and
/// installs without onboarding prefs) fall back to the defaults.
class PersonalTargets {
  const PersonalTargets({
    this.sleep = const SleepTarget(23 * 60),
    this.gymDaysPerWeek = 3,
    this.quranPagesPerDay = 5,
  });

  final SleepTarget sleep;
  final int gymDaysPerWeek;
  final int quranPagesPerDay;
}
