import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';

/// Which reminders are on, and the editable wind-down time.
///
/// Stored as scalars in the LocalStore `settings` box (device-only on
/// purpose: notifications are per-phone, so they don't need Supabase).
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
    this.logReminder = true,
    this.windDown = true,
    this.windDownHour = defaultWindDownHour,
    this.windDownMinute = defaultWindDownMinute,
    this.weeklyReview = true,
  });

  /// Defaults: everything on, wind-down at 22:00 (1h before a 23:00 sleep).
  static const defaults = NotificationPrefs();
  static const defaultWindDownHour = 22;
  static const defaultWindDownMinute = 0;

  // Keys in the `settings` box.
  static String prayerKey(Prayer p) => 'notif.prayer.${p.name}';
  static const morningKey = 'notif.morning';
  static const logReminderKey = 'notif.log_reminder';
  static const windDownKey = 'notif.wind_down';
  static const windDownHourKey = 'notif.wind_down_hour';
  static const windDownMinuteKey = 'notif.wind_down_minute';
  static const weeklyReviewKey = 'notif.weekly_review';

  final Map<Prayer, bool> prayers;
  final bool morning;
  final bool logReminder;
  final bool windDown;
  final int windDownHour;
  final int windDownMinute;
  final bool weeklyReview;

  bool prayerOn(Prayer p) => prayers[p] ?? true;

  /// Missing keys fall back to [defaults] (first launch = everything on).
  factory NotificationPrefs.fromStore(LocalStore store) => NotificationPrefs(
        prayers: {
          for (final p in Prayer.values) p: store.getBool(prayerKey(p)) ?? true,
        },
        morning: store.getBool(morningKey) ?? defaults.morning,
        logReminder: store.getBool(logReminderKey) ?? defaults.logReminder,
        windDown: store.getBool(windDownKey) ?? defaults.windDown,
        windDownHour: store.getInt(windDownHourKey) ?? defaultWindDownHour,
        windDownMinute: store.getInt(windDownMinuteKey) ?? defaultWindDownMinute,
        weeklyReview: store.getBool(weeklyReviewKey) ?? defaults.weeklyReview,
      );

  Future<void> saveTo(LocalStore store) async {
    for (final p in Prayer.values) {
      await store.setBool(prayerKey(p), value: prayerOn(p));
    }
    await store.setBool(morningKey, value: morning);
    await store.setBool(logReminderKey, value: logReminder);
    await store.setBool(windDownKey, value: windDown);
    await store.setInt(windDownHourKey, windDownHour);
    await store.setInt(windDownMinuteKey, windDownMinute);
    await store.setBool(weeklyReviewKey, value: weeklyReview);
  }

  NotificationPrefs withPrayer(Prayer p, {required bool on}) =>
      copyWith(prayers: {...prayers, p: on});

  NotificationPrefs copyWith({
    Map<Prayer, bool>? prayers,
    bool? morning,
    bool? logReminder,
    bool? windDown,
    int? windDownHour,
    int? windDownMinute,
    bool? weeklyReview,
  }) =>
      NotificationPrefs(
        prayers: prayers ?? this.prayers,
        morning: morning ?? this.morning,
        logReminder: logReminder ?? this.logReminder,
        windDown: windDown ?? this.windDown,
        windDownHour: windDownHour ?? this.windDownHour,
        windDownMinute: windDownMinute ?? this.windDownMinute,
        weeklyReview: weeklyReview ?? this.weeklyReview,
      );

  @override
  List<Object?> get props => [
        for (final p in Prayer.values) prayerOn(p),
        morning,
        logReminder,
        windDown,
        windDownHour,
        windDownMinute,
        weeklyReview,
      ];
}
