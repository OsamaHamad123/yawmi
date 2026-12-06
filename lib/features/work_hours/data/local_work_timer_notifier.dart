import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/l10n/strings_ar.dart';
import '../../notifications/domain/notification_ids.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../domain/work_summary.dart';
import '../domain/work_timer_notifier.dart';

/// flutter_local_notifications implementation of [WorkTimerNotifier].
///
/// Why a foreground service this time (the focus timer has none): Android
/// only paints a notification in the app's colour (`colorized`) when it
/// belongs to one, and it keeps the timer first in the shade and safe from
/// battery savers. The timer state still lives in the settings box, so a
/// killed service loses nothing.
///
/// The buttons have no `showsUserInterface`, so Android hands them to
/// `onNotificationActionInBackground` and the app never opens.
class LocalWorkTimerNotifier implements WorkTimerNotifier {
  LocalWorkTimerNotifier(
    this._scheduler, {
    FlutterLocalNotificationsPlugin? plugin,
    this._inBackground = false,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Its init() initializes the plugin with the app's background action
  /// callback (and the time zone); a second initialize() could replace it.
  final NotificationScheduler _scheduler;
  final FlutterLocalNotificationsPlugin _plugin;

  /// Called from a notification button's isolate: the service already
  /// runs, so we update its notification instead of starting it again.
  final bool _inBackground;
  bool _channel = false;

  static const stopActionId = 'work.stop';
  static const pauseActionId = 'work.pause';
  static const resumeActionId = 'work.resume';
  static const actionIds = {stopActionId, pauseActionId, resumeActionId};

  /// "Still working?" from 2 hours on, every hour, up to the cap.
  static const firstCheckHour = 2;
  static int get _capHour => WorkSummary.timerCapMinutes ~/ 60;

  static const icon = '@drawable/ic_stat_daab';
  static const _brand = Color(0xFF3B3F9E);
  static const _channelId = 'work_running';

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const _stop = AndroidNotificationAction(
    stopActionId,
    WorkStrings.notifStop,
    cancelNotification: false,
  );
  static const _pause = AndroidNotificationAction(
    pauseActionId,
    WorkStrings.notifPause,
    cancelNotification: false,
  );
  static const _resume = AndroidNotificationAction(
    resumeActionId,
    WorkStrings.notifResume,
    cancelNotification: false,
  );

  /// The big indigo card. [since] = counting up from there; null = a break.
  static AndroidNotificationDetails _ongoing({DateTime? since}) => AndroidNotificationDetails(
    _channelId,
    WorkStrings.channelRunning,
    channelDescription: WorkStrings.channelRunningDesc,
    importance: Importance.low,
    priority: Priority.high,
    icon: icon,
    color: _brand,
    colorized: true,
    ongoing: true,
    autoCancel: false,
    onlyAlertOnce: true,
    silent: true,
    category: AndroidNotificationCategory.stopwatch,
    visibility: NotificationVisibility.public,
    showWhen: since != null,
    when: since?.millisecondsSinceEpoch,
    usesChronometer: since != null,
    actions: since != null ? const [_pause, _stop] : const [_resume, _stop],
  );

  static AndroidNotificationDetails get _check => const AndroidNotificationDetails(
    _channelId,
    WorkStrings.channelRunning,
    channelDescription: WorkStrings.channelRunningDesc,
    icon: icon,
    color: _brand,
    category: AndroidNotificationCategory.reminder,
    actions: [_stop],
  );

  Future<bool> _ready() async {
    if (!_supported) return false;
    await _scheduler.init();
    if (!_channel) {
      // Default importance for the hourly checks; the ongoing one itself is
      // silent (its details say so).
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          WorkStrings.channelRunning,
          description: WorkStrings.channelRunningDesc,
          playSound: false,
        ),
      );
      _channel = true;
    }
    return true;
  }

  static String _name(String client) => client.isEmpty ? WorkStrings.title : client;

  /// Starts the service, or just updates its notification.
  Future<void> _showOngoing(String title, String body, AndroidNotificationDetails details) async {
    final android = _android;
    if (!_inBackground && android != null) {
      try {
        await android.startForegroundService(
          id: NotificationIds.workRunning,
          title: title,
          body: body,
          notificationDetails: details,
          startType: AndroidServiceStartType.startRedeliverIntent,
          foregroundServiceTypes: {AndroidServiceForegroundType.foregroundServiceTypeSpecialUse},
        );
        return;
      } catch (e) {
        // Refused by the OS: the plain (uncoloured) ongoing one still works.
        debugPrint('Work timer service refused: $e');
      }
    }
    await _plugin.show(
      id: NotificationIds.workRunning,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: details),
    );
  }

  @override
  Future<void> showRunning({required String client, required DateTime startedAt}) =>
      _guard(() async {
        await _showOngoing(
          WorkStrings.notifRunningTitle(_name(client)),
          WorkStrings.notifRunningBody,
          _ongoing(since: startedAt),
        );
        await _scheduleChecks(_name(client), startedAt);
      });

  @override
  Future<void> showPaused({required String client, required int minutes}) => _guard(() async {
    await _cancelChecks();
    await _showOngoing(
      WorkStrings.notifPausedTitle(_name(client)),
      WorkStrings.notifPausedBody(minutes),
      _ongoing(),
    );
  });

  /// Hourly from [firstCheckHour], then one at the cap; past ones skipped.
  /// A nudge, not an alarm: a few minutes late in Doze is fine.
  Future<void> _scheduleChecks(String client, DateTime startedAt) async {
    await _cancelChecks();
    final now = DateTime.now();
    for (var h = firstCheckHour; h <= _capHour; h++) {
      final at = startedAt.add(Duration(hours: h));
      if (at.isBefore(now)) continue;
      final cap = h == _capHour;
      await _plugin.zonedSchedule(
        id: NotificationIds.workCheck(h),
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        notificationDetails: NotificationDetails(android: _check),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: cap ? WorkStrings.notifCapTitle : WorkStrings.notifCheckTitle(client),
        body: cap ? WorkStrings.notifCapBody : WorkStrings.notifCheckBody(h),
      );
    }
  }

  Future<void> _cancelChecks() async {
    for (var h = firstCheckHour; h <= _capHour; h++) {
      await _plugin.cancel(id: NotificationIds.workCheck(h));
    }
  }

  @override
  Future<void> clear() => _guard(() async {
    await _cancelChecks();
    try {
      await _android?.stopForegroundService();
    } catch (e) {
      debugPrint('Work timer service stop failed: $e');
    }
    await _plugin.cancel(id: NotificationIds.workRunning);
  });

  @override
  Future<void> showSaved(int minutes, {bool capped = false}) => _guard(
    () => _plugin.show(
      id: NotificationIds.workSaved,
      title: capped ? WorkStrings.notifSavedCapped : WorkStrings.notifSaved(minutes),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          WorkStrings.channelRunning,
          channelDescription: WorkStrings.channelRunningDesc,
          importance: Importance.low,
          priority: Priority.low,
          icon: icon,
          color: _brand,
          silent: true,
          // A capped save stays until read; a normal one goes by itself.
          timeoutAfter: capped ? null : 6000,
        ),
      ),
    ),
  );

  /// Notifications are a nice-to-have: the timer works without them.
  Future<void> _guard(Future<void> Function() f) async {
    try {
      if (await _ready()) await f();
    } catch (e) {
      debugPrint('Work timer notification failed: $e');
    }
  }
}
