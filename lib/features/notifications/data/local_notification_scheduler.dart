import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get_it/get_it.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../week/domain/open_tasks_counter.dart';
import '../domain/notification_ids.dart';
import '../domain/notification_prefs.dart';
import '../domain/notification_scheduler.dart';

/// flutter_local_notifications implementation of [NotificationScheduler].
///
/// Decision: every schedule uses [AndroidScheduleMode.inexactAllowWhileIdle].
/// Exact alarms need SCHEDULE_EXACT_ALARM (a user-granted special permission
/// on Android 14+); a reminder a few minutes late is fine for this app, so we
/// skip that permission entirely.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler(this._sl, {FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final GetIt _sl;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _fallbackZone = 'Africa/Cairo';
  static const _daysAhead = 7; // today + next 6 days
  static const _prayersChannelId = 'prayers';
  static const _remindersChannelId = 'daily_reminders';
  static const _mode = AndroidScheduleMode.inexactAllowWhileIdle;

  static const _prayersChannel = AndroidNotificationChannel(
    _prayersChannelId,
    NotificationsStrings.prayersChannel,
    description: NotificationsStrings.prayersChannelDesc,
    importance: Importance.high,
  );
  static const _remindersChannel = AndroidNotificationChannel(
    _remindersChannelId,
    NotificationsStrings.remindersChannel,
    description: NotificationsStrings.remindersChannelDesc,
  );

  static const _prayerDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _prayersChannelId,
      NotificationsStrings.prayersChannel,
      channelDescription: NotificationsStrings.prayersChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
  static const _reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _remindersChannelId,
      NotificationsStrings.remindersChannel,
      channelDescription: NotificationsStrings.remindersChannelDesc,
    ),
  );

  /// The app only ships on Android; elsewhere (tests, desktop dev) we no-op.
  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      tzdata.initializeTimeZones();
      await _setLocalZone();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _android?.createNotificationChannel(_prayersChannel);
      await _android?.createNotificationChannel(_remindersChannel);
      _ready = true;
    } catch (e) {
      // Notifications are a nice-to-have: never let them crash startup.
      debugPrint('Notifications init failed: $e');
    }
  }

  Future<void> _setLocalZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation(_fallbackZone));
    }
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    // Below Android 13 there's no runtime permission: the call returns true.
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> rescheduleAll() async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final prefs = NotificationPrefs.fromStore(_sl<LocalStore>());
      final now = tz.TZDateTime.now(tz.local);
      final today = Dates.dateOnly(DateTime.now());

      for (var offset = 0; offset < _daysAhead; offset++) {
        final day = today.add(Duration(days: offset));
        await _schedulePrayers(prefs, day, offset, now);
        if (prefs.morning) await _scheduleMorning(day, offset, now);
        if (prefs.logReminder) await _scheduleLogNag(day, offset, now);
      }
      if (prefs.windDown) await _scheduleWindDown(prefs, now);
      if (prefs.weeklyReview) await _scheduleWeeklyReview(now);
    } catch (e) {
      debugPrint('Notifications reschedule failed: $e');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  @override
  Future<void> onDayLogged(DateTime date) async {
    if (!_ready) return;
    await _plugin.cancel(id: NotificationIds.logReminder(Dates.dateOnly(date)));
  }

  // ---------------------------------------------------------------------------

  Future<void> _schedulePrayers(
    NotificationPrefs prefs,
    DateTime day,
    int offset,
    tz.TZDateTime now,
  ) async {
    final city = PrayerCities.byId(_sl<ProfileRepository>().current().city);
    final times = _sl<PrayerTimesService>().forDate(day, city: city);
    for (final p in Prayer.values) {
      if (!prefs.prayerOn(p)) continue;
      final at = tz.TZDateTime.from(times[p], tz.local);
      if (!at.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: NotificationIds.prayer(offset, p),
        scheduledDate: at,
        notificationDetails: _prayerDetails,
        androidScheduleMode: _mode,
        title: NotificationsStrings.prayerTitle(_prayerName(p)),
        body: NotificationsStrings.prayerBody,
      );
    }
  }

  Future<void> _scheduleMorning(DateTime day, int offset, tz.TZDateTime now) async {
    final at = _at(day, 7, 30);
    if (!at.isAfter(now)) return;
    // Only today's count is trustworthy; later days get a generic body and
    // are refreshed anyway the next time the app starts.
    final counter =
        _sl.isRegistered<OpenTasksCounter>() ? _sl<OpenTasksCounter>() : null;
    final body = offset == 0 && counter != null
        ? NotificationsStrings.morningBody(counter.openThisWeek())
        : NotificationsStrings.morningBodyGeneric;
    await _plugin.zonedSchedule(
      id: NotificationIds.morning(offset),
      scheduledDate: at,
      notificationDetails: _reminderDetails,
      androidScheduleMode: _mode,
      title: NotificationsStrings.morningTitle,
      body: body,
    );
  }

  Future<void> _scheduleLogNag(DateTime day, int offset, tz.TZDateTime now) async {
    final at = _at(day, 21, 30);
    if (!at.isAfter(now)) return;
    if (offset == 0 && !_isUntouched(day)) return;
    await _plugin.zonedSchedule(
      id: NotificationIds.logReminder(day),
      scheduledDate: at,
      notificationDetails: _reminderDetails,
      androidScheduleMode: _mode,
      title: NotificationsStrings.logTitle,
      body: NotificationsStrings.logBody,
    );
  }

  bool _isUntouched(DateTime day) {
    final json = _sl<LocalStore>().get('days', Dates.key(day));
    if (json == null) return true;
    try {
      return DayLog.fromJson(json).isUntouched;
    } catch (_) {
      return true;
    }
  }

  Future<void> _scheduleWindDown(NotificationPrefs prefs, tz.TZDateTime now) async {
    var at = _at(now, prefs.windDownHour, prefs.windDownMinute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: NotificationIds.windDown,
      scheduledDate: at,
      notificationDetails: _reminderDetails,
      androidScheduleMode: _mode,
      title: NotificationsStrings.windDownTitle,
      body: NotificationsStrings.windDownBody,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleWeeklyReview(tz.TZDateTime now) async {
    var at = _at(now, 10, 0);
    while (at.weekday != DateTime.friday || !at.isAfter(now)) {
      at = at.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: NotificationIds.weeklyReview,
      scheduledDate: at,
      notificationDetails: _reminderDetails,
      androidScheduleMode: _mode,
      title: NotificationsStrings.weeklyReviewTitle,
      body: NotificationsStrings.weeklyReviewBody,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  tz.TZDateTime _at(DateTime day, int hour, int minute) =>
      tz.TZDateTime(tz.local, day.year, day.month, day.day, hour, minute);

  static String _prayerName(Prayer p) => switch (p) {
        Prayer.fajr => NotificationsStrings.fajr,
        Prayer.dhuhr => NotificationsStrings.dhuhr,
        Prayer.asr => NotificationsStrings.asr,
        Prayer.maghrib => NotificationsStrings.maghrib,
        Prayer.isha => NotificationsStrings.isha,
      };
}
