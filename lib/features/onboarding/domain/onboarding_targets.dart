import 'package:equatable/equatable.dart';

/// Personal daily/weekly targets picked during onboarding.
///
/// Stored on the device only for now (see [OnboardingPrefs]); a later wave
/// can move them to the `profiles` row once the schema has columns for them.
class OnboardingTargets extends Equatable {
  const OnboardingTargets({
    this.quranPagesPerDay = defaultQuranPages,
    this.gymDaysPerWeek = defaultGymDays,
    this.sleepMinutes = defaultSleepMinutes,
  });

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

  OnboardingTargets copyWith({int? quranPagesPerDay, int? gymDaysPerWeek, int? sleepMinutes}) =>
      OnboardingTargets(
        quranPagesPerDay: (quranPagesPerDay ?? this.quranPagesPerDay).clamp(
          quranRange.min,
          quranRange.max,
        ),
        gymDaysPerWeek: (gymDaysPerWeek ?? this.gymDaysPerWeek).clamp(gymRange.min, gymRange.max),
        sleepMinutes: (sleepMinutes ?? this.sleepMinutes) % (24 * 60),
      );

  Map<String, dynamic> toJson() => {
    'quran_pages_per_day': quranPagesPerDay,
    'gym_days_per_week': gymDaysPerWeek,
    'sleep_minutes': sleepMinutes,
  };

  /// Lenient: unknown/missing keys fall back to the defaults.
  factory OnboardingTargets.fromJson(Map<String, dynamic> json) =>
      const OnboardingTargets().copyWith(
        quranPagesPerDay: json['quran_pages_per_day'] as int?,
        gymDaysPerWeek: json['gym_days_per_week'] as int?,
        sleepMinutes: json['sleep_minutes'] as int?,
      );

  @override
  List<Object?> get props => [quranPagesPerDay, gymDaysPerWeek, sleepMinutes];
}
