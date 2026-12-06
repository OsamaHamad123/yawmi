import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../onboarding/data/local_onboarding_repository.dart';

/// Which reminders are on, and their editable times.
///
/// Stored as scalars in the LocalStore `settings` box (device-only on
/// purpose: notifications are per-phone, so they don't need Supabase).
///
/// Wind-down follows the bedtime of the personal targets ("أهدافي") minus
/// one hour, until the user picks a time himself ([windDownCustom]).
class NotificationPrefs extends Equatable {
  const NotificationPrefs({
    this.prayers = const {
      Prayer.fajr: true,
      Prayer.dhuhr: true,
      Prayer.asr: true,
      Prayer.maghrib: true,
      Prayer.isha: true,
    },
    this.morning = true,
    this.morningHour = defaultMorningHour,
    this.morningMinute = defaultMorningMinute,
    this.logReminder = true,
    this.logHour = defaultLogHour,
    this.logMinute = defaultLogMinute,
    this.windDown = true,
    this.windDownHour = defaultWindDownHour,
    this.windDownMinute = defaultWindDownMinute,
    this.windDownCustom = false,
    this.weeklyReview = true,
  });

  /// Defaults: everything on, brief 07:30, nudge 21:30, wind-down 22:00
  /// (1h before the default 23:00 bedtime).
  static const defaults = NotificationPrefs();
  static const defaultMorningHour = 7, defaultMorningMinute = 30;
  static const defaultLogHour = 21, defaultLogMinute = 30;
  static const defaultWindDownHour = 22;
  static const defaultWindDownMinute = 0;

  // Keys in the `settings` box.
  static String prayerKey(Prayer p) => 'notif.prayer.${p.name}';
  static const morningKey = 'notif.morning';
  static const morningHourKey = 'notif.morning_hour';
  static const morningMinuteKey = 'notif.morning_minute';
  static const logReminderKey = 'notif.log_reminder';
  static const logHourKey = 'notif.log_hour';
  static const logMinuteKey = 'notif.log_minute';
  static const windDownKey = 'notif.wind_down';
  static const windDownHourKey = 'notif.wind_down_hour';
  static const windDownMinuteKey = 'notif.wind_down_minute';
  static const windDownCustomKey = 'notif.wind_down_custom';
  static const weeklyReviewKey = 'notif.weekly_review';

  final Map<Prayer, bool> prayers;
  final bool morning;
  final int morningHour;
  final int morningMinute;
  final bool logReminder;
  final int logHour;
  final int logMinute;
  final bool windDown;

  /// The effective wind-down time (custom, or bedtime − 1h).
  final int windDownHour;
  final int windDownMinute;

  /// True once the user picked the wind-down time himself.
  final bool windDownCustom;
  final bool weeklyReview;

  bool prayerOn(Prayer p) => prayers[p] ?? true;

  /// One hour before a bedtime given in minutes after midnight.
  static ({int hour, int minute}) windDownFor(int bedtimeMinutes) {
    final m = (bedtimeMinutes - 60) % (24 * 60);
    return (hour: m ~/ 60, minute: m % 60);
  }

  /// Missing keys fall back to [defaults] (first launch = everything on).
  /// The wind-down default comes from the personal targets' bedtime.
  factory NotificationPrefs.fromStore(LocalStore store) {
    final storedHour = store.getInt(windDownHourKey);
    final storedMinute = store.getInt(windDownMinuteKey);
    // Before the flag existed every save wrote 22:00; only a different
    // stored time means he really picked one.
    final custom =
        store.getBool(windDownCustomKey) ??
        (storedHour != null &&
            (storedHour, storedMinute ?? 0) != (defaultWindDownHour, defaultWindDownMinute));
    final derived = windDownFor(LocalOnboardingPrefs(store).read().sleepMinutes);
    return NotificationPrefs(
      prayers: {for (final p in Prayer.values) p: store.getBool(prayerKey(p)) ?? true},
      morning: store.getBool(morningKey) ?? defaults.morning,
      morningHour: store.getInt(morningHourKey) ?? defaultMorningHour,
      morningMinute: store.getInt(morningMinuteKey) ?? defaultMorningMinute,
      logReminder: store.getBool(logReminderKey) ?? defaults.logReminder,
      logHour: store.getInt(logHourKey) ?? defaultLogHour,
      logMinute: store.getInt(logMinuteKey) ?? defaultLogMinute,
      windDown: store.getBool(windDownKey) ?? defaults.windDown,
      windDownHour: custom ? storedHour ?? defaultWindDownHour : derived.hour,
      windDownMinute: custom ? storedMinute ?? defaultWindDownMinute : derived.minute,
      windDownCustom: custom,
      weeklyReview: store.getBool(weeklyReviewKey) ?? defaults.weeklyReview,
    );
  }

  Future<void> saveTo(LocalStore store) async {
    for (final p in Prayer.values) {
      await store.setBool(prayerKey(p), value: prayerOn(p));
    }
    await store.setBool(morningKey, value: morning);
    await store.setInt(morningHourKey, morningHour);
    await store.setInt(morningMinuteKey, morningMinute);
    await store.setBool(logReminderKey, value: logReminder);
    await store.setInt(logHourKey, logHour);
    await store.setInt(logMinuteKey, logMinute);
    await store.setBool(windDownKey, value: windDown);
    await store.setBool(windDownCustomKey, value: windDownCustom);
    // A derived time is not stored: it keeps following the bedtime.
    if (windDownCustom) {
      await store.setInt(windDownHourKey, windDownHour);
      await store.setInt(windDownMinuteKey, windDownMinute);
    } else {
      await store.delete('settings', windDownHourKey);
      await store.delete('settings', windDownMinuteKey);
    }
    await store.setBool(weeklyReviewKey, value: weeklyReview);
  }

  NotificationPrefs withPrayer(Prayer p, {required bool on}) =>
      copyWith(prayers: {...prayers, p: on});

  /// Passing [windDownHour] / [windDownMinute] makes the wind-down custom
  /// (the time picker), unless [windDownCustom] says otherwise.
  NotificationPrefs copyWith({
    Map<Prayer, bool>? prayers,
    bool? morning,
    int? morningHour,
    int? morningMinute,
    bool? logReminder,
    int? logHour,
    int? logMinute,
    bool? windDown,
    int? windDownHour,
    int? windDownMinute,
    bool? windDownCustom,
    bool? weeklyReview,
  }) => NotificationPrefs(
    prayers: prayers ?? this.prayers,
    morning: morning ?? this.morning,
    morningHour: morningHour ?? this.morningHour,
    morningMinute: morningMinute ?? this.morningMinute,
    logReminder: logReminder ?? this.logReminder,
    logHour: logHour ?? this.logHour,
    logMinute: logMinute ?? this.logMinute,
    windDown: windDown ?? this.windDown,
    windDownHour: windDownHour ?? this.windDownHour,
    windDownMinute: windDownMinute ?? this.windDownMinute,
    windDownCustom:
        windDownCustom ?? (windDownHour != null || windDownMinute != null || this.windDownCustom),
    weeklyReview: weeklyReview ?? this.weeklyReview,
  );

  @override
  List<Object?> get props => [
    for (final p in Prayer.values) prayerOn(p),
    morning,
    morningHour,
    morningMinute,
    logReminder,
    logHour,
    logMinute,
    windDown,
    windDownHour,
    windDownMinute,
    windDownCustom,
    weeklyReview,
  ];
}
