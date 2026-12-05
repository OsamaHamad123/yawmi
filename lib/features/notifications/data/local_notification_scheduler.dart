import 'dart:ui';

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
import '../../auth/domain/auth_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../../week/domain/open_tasks_counter.dart';
import '../background/notifications_background.dart';
import '../domain/notification_ids.dart';
import '../domain/notification_permission.dart';
import '../domain/notification_plan.dart';
import '../domain/notification_prefs.dart';
import '../domain/notification_scheduler.dart';
import '../domain/prayer_action.dart';

/// flutter_local_notifications implementation of [NotificationScheduler].
///
/// Decision: every schedule uses [AndroidScheduleMode.inexactAllowWhileIdle].
/// Exact alarms need SCHEDULE_EXACT_ALARM (a user-granted special permission
/// on Android 14+); a reminder a few minutes late is fine for this app, so we
/// skip that permission entirely.
///
/// Runs in two places: the app ([LocalNotificationScheduler.fromLocator]) and
/// background isolates without Supabase ([LocalNotificationScheduler.background]),
/// which read the user id and city the app last remembered in the cache.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({
    required this._store,
    required this._prayers,
    required this._userId,
    required this._cityId,
    this._openTasks,
    this._rememberContext = true,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// App side: live auth/profile, today's open-task count for 07:30.
  factory LocalNotificationScheduler.fromLocator(GetIt sl) => LocalNotificationScheduler(
        store: sl<LocalStore>(),
        prayers: sl<PrayerTimesService>(),
        userId: () => sl<AuthRepository>().userId,
        cityId: () => sl<ProfileRepository>().current().city,
        // Optional: only if the week feature registered it.
        openTasks: sl.isRegistered<OpenTasksCounter>()
            ? () => sl<OpenTasksCounter>().openThisWeek()
            : null,
      );

  /// Background side: cache only (no Supabase in that isolate).
  factory LocalNotificationScheduler.background(LocalStore store) => LocalNotificationScheduler(
        store: store,
        prayers: PrayerTimesService(),
        userId: () => store.getString(userIdKey),
        cityId: () => store.getString(cityKey),
        rememberContext: false,
      );

  /// What the background isolate needs to rebuild the schedule, remembered
  /// on every app-side reschedule. Wiped with the cache on sign-out, which
  /// is exactly when the background job must stop scheduling.
  static const userIdKey = 'notif.bg.user_id';
  static const cityKey = 'notif.bg.city';
  static const permissionAskedKey = 'notif.permission_asked';

  final LocalStore _store;
  final PrayerTimesService _prayers;
  final String? Function() _userId;
  final String? Function() _cityId;
  final int Function()? _openTasks;
  final bool _rememberContext;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _fallbackZone = 'Africa/Cairo';
  static const _icon = '@drawable/ic_stat_daab';
  // Brand indigo (04-brand.md); tints the small icon in the expanded header.
  static const _brand = Color(0xFF3B3F9E);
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

  static const prayerDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _prayersChannelId,
      NotificationsStrings.prayersChannel,
      channelDescription: NotificationsStrings.prayersChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: _icon,
      color: _brand,
      // No showsUserInterface: the tap is handled headless in the background
      // isolate (see notifications_background.dart); the notification goes away.
      actions: [
        AndroidNotificationAction(
          PrayerAction.doneActionId,
          NotificationsStrings.prayedAction,
        ),
      ],
    ),
  );
  static const _reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _remindersChannelId,
      NotificationsStrings.remindersChannel,
      channelDescription: NotificationsStrings.remindersChannelDesc,
      icon: _icon,
      color: _brand,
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
          android: AndroidInitializationSettings(_icon),
        ),
        // Registered from every isolate that initializes the plugin, so the
        // stored callback handle always points at the current build.
        onDidReceiveBackgroundNotificationResponse: onNotificationActionInBackground,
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

  // --- Permission -------------------------------------------------------------

  @override
  Future<NotificationPermissionStatus> permissionStatus() async {
    await init();
    if (!_ready) return NotificationPermissionStatus.unsupported;
    final enabled = await _android?.areNotificationsEnabled() ?? false;
    return enabled ? NotificationPermissionStatus.granted : NotificationPermissionStatus.denied;
  }

  @override
  bool get permissionAsked => _store.getBool(permissionAskedKey) ?? false;

  @override
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    await _store.setBool(permissionAskedKey, value: true);
    // Below Android 13 there's no runtime permission: the call returns true.
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> requestPermissionIfNeverAsked() async {
    final status = await permissionStatus();
    if (status == NotificationPermissionStatus.unsupported) return false;
    if (status == NotificationPermissionStatus.granted) return true;
    // Asked before and refused: don't nag; Settings/onboarding show the state.
    if (permissionAsked) return false;
    return requestPermission();
  }

  // --- Scheduling -------------------------------------------------------------

  @override
  Future<void> rescheduleAll() async {
    await init();
    if (!_ready) return;
    try {
      final uid = _userId();
      if (uid == null || uid.isEmpty) {
        // Signed out: nothing personal to remind about.
        await _plugin.cancelAllPendingNotifications();
        return;
      }
      final cityId = _cityId();
      if (_rememberContext) {
        await _store.setString(userIdKey, uid);
        if (cityId != null) await _store.setString(cityKey, cityId);
      }
      final city = PrayerCities.byId(cityId);
      final plan = NotificationPlanner.plan(NotificationPlanInput(
        now: DateTime.now(),
        prefs: NotificationPrefs.fromStore(_store),
        prayerTimes: (day) => _prayers.forDate(day, city: city),
        isUntouched: _isUntouched,
        openTasksToday: _safeOpenTasks(),
      ));

      // Pending only: a prayer notification already on screen (not acted on
      // yet) must survive the daily rebuild.
      await _cancelPlanned();
      for (final n in plan) {
        await _schedule(n);
      }
    } catch (e) {
      debugPrint('Notifications reschedule failed: $e');
    }
  }

  /// Cancels the pending notifications of the plan, but not the ones other
  /// features own (the focus timer's end alarm, see
  /// [NotificationIds.keepOnReschedule]): `cancelAllPendingNotifications`
  /// would silently drop a running session's alarm.
  Future<void> _cancelPlanned() async {
    final pending = await _plugin.pendingNotificationRequests();
    if (!pending.any((p) => NotificationIds.keepOnReschedule(p.id))) {
      return _plugin.cancelAllPendingNotifications();
    }
    for (final p in pending) {
      if (!NotificationIds.keepOnReschedule(p.id)) await _plugin.cancel(id: p.id);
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

  /// Background "صلّيت ✓" failed: replace the notification with a hint to
  /// open the app (03-ux-screens §5).
  /// Static on purpose: it must work even when the cache can't be opened
  /// (often the reason we failed).
  static Future<void> showMarkFailed(int id, PrayerMark mark) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings(_icon)),
      onDidReceiveBackgroundNotificationResponse: onNotificationActionInBackground,
    );
    await plugin.show(
      id: id,
      title: NotificationsStrings.prayerTitle(NotificationPlanner.prayerName(mark.prayer)),
      body: NotificationsStrings.prayedFailedBody,
      notificationDetails: _reminderDetails,
    );
  }

  Future<void> _schedule(PlannedNotification n) => _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        notificationDetails: switch (n.channel) {
          NotificationChannelKind.prayers => prayerDetails,
          NotificationChannelKind.reminders => _reminderDetails,
        },
        androidScheduleMode: _mode,
        title: n.title,
        body: n.body,
        payload: n.payload,
        matchDateTimeComponents: switch (n.repeat) {
          NotificationRepeat.none => null,
          NotificationRepeat.daily => DateTimeComponents.time,
          NotificationRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
        },
      );

  int? _safeOpenTasks() {
    try {
      return _openTasks?.call();
    } catch (_) {
      return null;
    }
  }

  bool _isUntouched(DateTime day) {
    final json = _store.get('days', Dates.key(day));
    if (json == null) return true;
    try {
      return DayLog.fromJson(json).isUntouched;
    } catch (_) {
      return true;
    }
  }
}
