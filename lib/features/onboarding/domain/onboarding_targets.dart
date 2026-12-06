import 'package:equatable/equatable.dart';

/// Personal daily/weekly targets picked during onboarding and edited later
/// in Settings ("أهدافي"). One object, one source of truth: Today, the
/// notifications, insights and the reviews all read it.
///
/// Stored on the device only for now (see [OnboardingPrefs]); a later wave
/// can move them to the `profiles` row once the schema has columns for them.
class OnboardingTargets extends Equatable {
  const OnboardingTargets({
    this.quranPagesPerDay = defaultQuranPages,
    this.gymDaysPerWeek = defaultGymDays,
    this.sleepMinutes = defaultSleepMinutes,
    Set<int>? gymWeekdays,
  }) : _pickedWeekdays = gymWeekdays;

  static const defaultQuranPages = 5;
  static const defaultGymDays = 3;

  /// 23:00, matching the notifications' default wind-down at 22:00.
  static const defaultSleepMinutes = 23 * 60;

  static const quranRange = (min: 1, max: 60);
  static const gymRange = (min: 0, max: 7);

  final int quranPagesPerDay;
  final int gymDaysPerWeek;

  /// Target bedtime, minutes after midnight (0..1439).
  final int sleepMinutes;

  /// Weekdays picked in Settings; null = derived from [gymDaysPerWeek].
  final Set<int>? _pickedWeekdays;

  /// Gym days as `DateTime.weekday` values. Onboarding only asks "how many
  /// days"; the spread below (week starts Sunday, rest days between) is the
  /// default until he picks the exact days in Settings.
  Set<int> get gymWeekdays => _pickedWeekdays ?? spreadFor(gymDaysPerWeek);

  static Set<int> spreadFor(int days) => switch (days) {
    <= 0 => const {},
    1 => const {DateTime.sunday},
    2 => const {DateTime.sunday, DateTime.wednesday},
    3 => const {DateTime.sunday, DateTime.tuesday, DateTime.thursday},
    4 => const {DateTime.sunday, DateTime.monday, DateTime.wednesday, DateTime.thursday},
    5 => const {
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
    },
    6 => const {
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
    },
    _ => const {1, 2, 3, 4, 5, 6, 7},
  };

  /// Changing the count drops picked days that no longer match it; picking
  /// days sets the count to match.
  OnboardingTargets copyWith({
    int? quranPagesPerDay,
    int? gymDaysPerWeek,
    int? sleepMinutes,
    Set<int>? gymWeekdays,
  }) {
    final picked = gymWeekdays?.where((d) => d >= 1 && d <= 7).toSet();
    final count = (picked?.length ?? gymDaysPerWeek ?? this.gymDaysPerWeek).clamp(
      gymRange.min,
      gymRange.max,
    );
    final keep = picked ?? (_pickedWeekdays?.length == count ? _pickedWeekdays : null);
    return OnboardingTargets(
      quranPagesPerDay: (quranPagesPerDay ?? this.quranPagesPerDay).clamp(
        quranRange.min,
        quranRange.max,
      ),
      gymDaysPerWeek: count,
      sleepMinutes: (sleepMinutes ?? this.sleepMinutes) % (24 * 60),
      gymWeekdays: keep,
    );
  }

  Map<String, dynamic> toJson() => {
    'quran_pages_per_day': quranPagesPerDay,
    'gym_days_per_week': gymDaysPerWeek,
    'sleep_minutes': sleepMinutes,
    if (_pickedWeekdays case final days?) 'gym_weekdays': days.toList()..sort(),
  };

  /// Lenient: unknown/missing keys fall back to the defaults.
  factory OnboardingTargets.fromJson(Map<String, dynamic> json) =>
      const OnboardingTargets().copyWith(
        quranPagesPerDay: json['quran_pages_per_day'] as int?,
        gymDaysPerWeek: json['gym_days_per_week'] as int?,
        sleepMinutes: json['sleep_minutes'] as int?,
        gymWeekdays: switch (json['gym_weekdays']) {
          final List<dynamic> days => days.whereType<int>().toSet(),
          _ => null,
        },
      );

  @override
  List<Object?> get props => [quranPagesPerDay, gymDaysPerWeek, sleepMinutes, _pickedWeekdays];
}
