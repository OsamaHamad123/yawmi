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
import '../../../core/program/program_calendar.dart';
import '../../../core/router/deep_links.dart';
import '../../../core/router/quick_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../ai/ai_injection.dart';
import '../../auth/domain/auth_repository.dart';
import '../../onboarding/data/local_onboarding_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../../ramadan/domain/ramadan_prefs.dart';
import '../../today/data/local_main_task_slot.dart';
import '../../today/data/local_shutdown_log.dart';
import '../../today/domain/day_ritual.dart';
import '../../today/domain/now_suggestion.dart';
import '../../week/domain/open_tasks_counter.dart';
import '../../work_hours/data/local_work_timer_store.dart';
import '../../work_hours/data/supabase_work_hours_repository.dart';
import '../../work_hours/domain/work_client.dart';
import '../../work_hours/domain/work_session.dart';
import '../../work_hours/domain/work_summary.dart';
import '../background/notifications_background.dart';
import '../domain/exact_alarm_access.dart';
import '../domain/notification_ids.dart';
import '../domain/notification_permission.dart';
import '../domain/notification_plan.dart';
import '../domain/notification_prefs.dart';
import '../domain/notification_scheduler.dart';
import '../domain/prayer_action.dart';
import '../domain/reminder_action.dart';

/// flutter_local_notifications implementation of [NotificationScheduler].
///
/// Decision: prayer reminders (and Ramadan suhoor) are exact when the user
/// allowed exact alarms ([ExactAlarmAccess]); everything else, and prayers
/// without that access, stays [AndroidScheduleMode.inexactAllowWhileIdle].
/// On-device test: an inexact alarm planned hours ahead got a one-hour
/// delivery window, too late for a prayer; a 21:30 nudge can be late.
///
/// Runs in two places: the app ([LocalNotificationScheduler.fromLocator]) and
/// background isolates without Supabase ([LocalNotificationScheduler.background]),
/// which read the user id and city the app last remembered in the cache.
class LocalNotificationScheduler implements NotificationScheduler, ExactAlarmAccess {
  LocalNotificationScheduler({
    required this._store,
    required this._prayers,
    required this._userId,
    required this._cityId,
    required this._programStart,
    this._openTasks,
    this._rememberContext = true,
    this._onOpenLink,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _shutdown = LocalShutdownLog(_store);

  /// App side: live auth/profile, today's open-task count for 07:30.
  factory LocalNotificationScheduler.fromLocator(GetIt sl) => LocalNotificationScheduler(
    store: sl<LocalStore>(),
    prayers: sl<PrayerTimesService>(),
    userId: () => sl<AuthRepository>().userId,
    cityId: () => sl<ProfileRepository>().current().city,
    programStart: () => sl<ProfileRepository>().current().programStart,
    // Optional: only if the week feature registered it.
    openTasks: sl.isRegistered<OpenTasksCounter>()
        ? () => sl<OpenTasksCounter>().openThisWeek()
        : null,
    // A tapped reminder carries a `daab://log/...` link (the 21:30 one
    // opens the evening ritual): hand it to the shell like a deep link.
    onOpenLink: (payload) {
      final uri = Uri.tryParse(payload);
      final link = uri == null ? null : DeepLinks.parse(uri);
      if (link is QuickLogLink && sl.isRegistered<PendingQuickLog>()) {
        sl<PendingQuickLog>().value = link.request;
      }
    },
  );

  /// Background side: cache only (no Supabase in that isolate).
  factory LocalNotificationScheduler.background(LocalStore store) => LocalNotificationScheduler(
    store: store,
    prayers: PrayerTimesService.fromStore(store),
    userId: () => store.getString(userIdKey),
    cityId: () => store.getString(cityKey),
    programStart: () => DateTime.tryParse(store.getString(programStartKey) ?? ''),
    rememberContext: false,
  );

  /// What the background isolate needs to rebuild the schedule, remembered
  /// on every app-side reschedule. Wiped with the cache on sign-out, which
  /// is exactly when the background job must stop scheduling.
  static const userIdKey = 'notif.bg.user_id';
  static const cityKey = 'notif.bg.city';
  static const programStartKey = 'notif.bg.program_start';
  static const permissionAskedKey = 'notif.permission_asked';

  final LocalStore _store;
  final PrayerTimesService _prayers;
  final String? Function() _userId;
  final String? Function() _cityId;
  final DateTime? Function() _programStart;
  final int Function()? _openTasks;
  final bool _rememberContext;
  final void Function(String payload)? _onOpenLink;
  final FlutterLocalNotificationsPlugin _plugin;
  final LocalShutdownLog _shutdown;
  bool _ready = false;

  static const _fallbackZone = 'Africa/Cairo';
  static const _icon = '@drawable/ic_stat_daab';
  // Brand indigo (04-brand.md); tints the small icon in the expanded header.
  static const _brand = Color(0xFF3B3F9E);
  static const _prayersChannelId = 'prayers';
  static const _remindersChannelId = 'daily_reminders';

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
        AndroidNotificationAction(PrayerAction.doneActionId, NotificationsStrings.prayedAction),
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

  /// A reminder with background buttons ("رايح أنام", "+صفحة", "صلّيت").
  /// Like the prayer button: no showsUserInterface, so the tap is handled
  /// headless by [onNotificationActionInBackground] and the notification
  /// goes away.
  static NotificationDetails _reminderWith(List<ReminderAction> actions, {Prayer? prayed}) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _remindersChannelId,
          NotificationsStrings.remindersChannel,
          channelDescription: NotificationsStrings.remindersChannelDesc,
          icon: _icon,
          color: _brand,
          actions: [
            for (final a in actions)
              AndroidNotificationAction(a.name, actionLabel(a, prayed: prayed)),
          ],
        ),
      );

  static String actionLabel(ReminderAction a, {Prayer? prayed}) => switch (a) {
    ReminderAction.sleepNow => NotificationsStrings.sleepNowAction,
    ReminderAction.quranPage => NotificationsStrings.quranPageAction,
    ReminderAction.prayedLatest => switch (prayed) {
      final p? => NotificationsStrings.prayedNamed(NotificationPlanner.prayerName(p)),
      null => NotificationsStrings.prayedLatestAction,
    },
  };

  /// The app only ships on Android; elsewhere (tests, desktop dev) we no-op.
  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      tzdata.initializeTimeZones();
      await _setLocalZone();
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings(_icon)),
        // Registered from every isolate that initializes the plugin, so the
        // stored callback handle always points at the current build.
        onDidReceiveBackgroundNotificationResponse: onNotificationActionInBackground,
        // App side only: a plain tap on a reminder (no action button).
        onDidReceiveNotificationResponse: _onOpenLink == null ? null : _onTap,
      );
      await _android?.createNotificationChannel(_prayersChannel);
      await _android?.createNotificationChannel(_remindersChannel);
      _ready = true;
      await _handleLaunchTap();
    } catch (e) {
      // Notifications are a nice-to-have: never let them crash startup.
      debugPrint('Notifications init failed: $e');
    }
  }

  void _onTap(NotificationResponse r) {
    final payload = r.payload;
    if (r.actionId != null || payload == null) return;
    _onOpenLink?.call(payload);
  }

  /// Cold start from a tapped reminder: the tap callback isn't called for
  /// the notification that launched the app, so ask the plugin.
  Future<void> _handleLaunchTap() async {
    if (_onOpenLink == null) return;
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if ((launch?.didNotificationLaunchApp ?? false) && response != null) _onTap(response);
    } catch (e) {
      debugPrint('Notification launch details failed: $e');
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

  @override
  Future<bool> canScheduleExact() async {
    await init();
    if (!_ready) return false;
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestExact() async {
    await init();
    if (!_ready) return false;
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Exact alarm request failed: $e');
    }
    final allowed = await canScheduleExact();
    if (allowed) await rescheduleAll();
    return allowed;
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
        final start = _programStart();
        if (start != null) await _store.setString(programStartKey, Dates.key(start));
      }
      final plan = NotificationPlanner.plan(_input(DateTime.now(), cityId));
      final exact = await canScheduleExact();

      // Pending only: a prayer notification already on screen (not acted on
      // yet) must survive the daily rebuild.
      await _cancelPlanned();
      for (final n in plan) {
        await _schedule(n, exact: exact);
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

  /// Everything the planner reads, from the cache (works in the background
  /// isolate too).
  NotificationPlanInput _input(DateTime now, String? cityId) {
    final city = PrayerCities.byId(cityId);
    final ramadan = RamadanPrefs.fromStore(_store);
    return NotificationPlanInput(
      now: now,
      prefs: NotificationPrefs.fromStore(_store),
      prayerTimes: (day) => _timesFor(day, city),
      dayLog: _dayLog,
      shutdownDone: (day) => DayRitual.shutdownDone(
        logged: _shutdown.isDone(day),
        tomorrow: _dayLog(Dates.addDays(day, 1)) ?? DayLog.empty('', Dates.addDays(day, 1)),
      ),
      openTasksToday: _safeOpenTasks(),
      // Personal targets from the same settings box (works in the
      // background isolate too): gym days + bedtime for the brief, eased
      // in over the first program weeks like Today's.
      targets: TodayTargets.personal(LocalOnboardingPrefs(_store).read())
          .ramped(ProgramCalendar(_programStart() ?? ProgramCalendar.defaultStart).rawWeek(now)),
      isRamadan: ramadan.isOn,
      suhoorBefore: ramadan.suhoorReminder ? Duration(minutes: ramadan.suhoorMinutes) : null,
      claudeMainTask: (day) => cachedClaudeMainTask(_store, day),
      mainTaskSlot: LocalMainTaskSlot(_store).slotOn,
      unloggedClient: (day) => WorkSummary.unloggedClient(
        _store.values(SupabaseWorkHoursRepository.clientsTable).map(WorkClient.fromJson).toList(),
        _store.values(SupabaseWorkHoursRepository.sessionsTable).map(WorkSession.fromJson).toList(),
        day: day,
        timerRunning: _workTimerRunning(),
      ),
    );
  }

  bool _workTimerRunning() {
    final t = LocalWorkTimerStore(_store);
    return t.read() != null && t.stoppedAt() == null;
  }

  /// Prayer times of [day] for the remembered city. The one place both the
  /// plan and the background "صلّيت" button get them from.
  DayPrayerTimes prayerTimesFor(DateTime day) => _timesFor(day, PrayerCities.byId(_cityId()));

  DayPrayerTimes _timesFor(DateTime day, PrayerCity city) => _prayers.forDate(day, city: city);

  /// Rebuilds [date]'s 21:30 nudge: it names what is *still* missing, and
  /// goes away once nothing is (L3). Cheap enough to run on every log.
  @override
  Future<void> onDayLogged(DateTime date) async {
    if (!_ready) return;
    final day = Dates.dateOnly(date);
    await _plugin.cancel(id: NotificationIds.logReminder(day));
    try {
      final now = DateTime.now();
      final offset = Dates.daysBetween(Dates.dateOnly(now), day);
      if (offset < 0 || offset >= NotificationPlanInput.defaultDaysAhead) return;
      final n = NotificationPlanner.evening(_input(now, _cityId()), day, offset);
      if (n != null) await _schedule(n);
    } catch (e) {
      debugPrint('Evening nudge refresh failed: $e');
    }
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

  /// Prayer times and suhoor are worth an exact alarm; the rest isn't.
  static bool timeCritical(PlannedNotification n) =>
      n.channel == NotificationChannelKind.prayers || NotificationIds.isRamadan(n.id);

  static AndroidScheduleMode modeFor(PlannedNotification n, {required bool exact}) =>
      exact && timeCritical(n)
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<void> _schedule(PlannedNotification n, {bool exact = false}) => _plugin.zonedSchedule(
    id: n.id,
    scheduledDate: tz.TZDateTime.from(n.at, tz.local),
    notificationDetails: switch (n.channel) {
      NotificationChannelKind.prayers => prayerDetails,
      NotificationChannelKind.reminders when n.actions.isNotEmpty => _reminderWith(
        n.actions,
        prayed: n.prayedPrayer,
      ),
      NotificationChannelKind.reminders => _reminderDetails,
    },
    androidScheduleMode: modeFor(n, exact: exact),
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

  DayLog? _dayLog(DateTime day) {
    final json = _store.get('days', Dates.key(day));
    if (json == null) return null;
    try {
      return DayLog.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}
