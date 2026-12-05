import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/l10n/strings_ar.dart';
import '../../notifications/domain/notification_ids.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../domain/focus_notifier.dart';
import '../domain/focus_session.dart';

/// flutter_local_notifications implementation of [FocusNotifier].
///
/// Why no foreground service: it needs a new manifest service + the
/// FOREGROUND_SERVICE(_SPECIAL_USE) permissions and Play declarations, for
/// a timer whose state is just two timestamps. Instead:
/// * an ongoing notification whose countdown is Android's own chronometer
///   (`chronometerCountDown`), so it stays right even if Dart is frozen or
///   the process is killed, and `timeoutAfter` removes it at the end;
/// * an alarm notification at the end time (exact if the OS allows exact
///   alarms for this app, otherwise inexact: may be a few minutes late in
///   Doze; the app itself completes on time whenever it is alive).
class LocalFocusNotifier implements FocusNotifier {
  LocalFocusNotifier(this._scheduler, {FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Its init() initializes the plugin (with the app's background action
  /// callback) and the local time zone; we reuse that instead of a second
  /// initialize() that could replace those callbacks.
  final NotificationScheduler _scheduler;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _channels = false;

  static const _icon = '@drawable/ic_stat_daab';
  static const _brand = Color(0xFF3B3F9E);
  static const _runningChannelId = 'focus_running';
  static const _doneChannelId = 'focus_done';

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> _ready() async {
    if (!_supported) return false;
    await _scheduler.init();
    if (!_channels) {
      // Low importance: a silent countdown, never a sound on every update.
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _runningChannelId,
          FocusStrings.channelRunning,
          description: FocusStrings.channelRunningDesc,
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
      );
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _doneChannelId,
          FocusStrings.channelDone,
          description: FocusStrings.channelDoneDesc,
          importance: Importance.high,
        ),
      );
      _channels = true;
    }
    return true;
  }

  static String _title(FocusSession s) =>
      FocusStrings.notifRunningTitle(s.goal.isEmpty ? FocusStrings.noGoal : s.goal);

  static AndroidNotificationDetails _ongoing({DateTime? countdownTo, Duration? timeout}) =>
      AndroidNotificationDetails(
        _runningChannelId,
        FocusStrings.channelRunning,
        channelDescription: FocusStrings.channelRunningDesc,
        importance: Importance.low,
        priority: Priority.low,
        icon: _icon,
        color: _brand,
        // Not swipeable while running (Android 14+ lets the user swipe ongoing
        // notifications anyway; the session itself is unaffected).
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        silent: true,
        category: AndroidNotificationCategory.progress,
        showWhen: countdownTo != null,
        when: countdownTo?.millisecondsSinceEpoch,
        usesChronometer: countdownTo != null,
        chronometerCountDown: countdownTo != null,
        timeoutAfter: timeout?.inMilliseconds,
      );

  static const _doneDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _doneChannelId,
      FocusStrings.channelDone,
      channelDescription: FocusStrings.channelDoneDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: _icon,
      color: _brand,
      category: AndroidNotificationCategory.alarm,
    ),
  );

  @override
  Future<void> showRunning(FocusSession session) => _guard(() async {
    final end = session.endsAt!;
    final left = end.difference(DateTime.now());
    await _plugin.show(
      id: NotificationIds.focusRunning,
      title: _title(session),
      body: FocusStrings.endsAt(FocusStrings.clock(end)),
      notificationDetails: NotificationDetails(
        android: _ongoing(countdownTo: end, timeout: left.isNegative ? Duration.zero : left),
      ),
    );
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: NotificationIds.focusDone,
      scheduledDate: tz.TZDateTime.from(end, tz.local),
      notificationDetails: _doneDetails,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: FocusStrings.doneTitle,
      body: FocusStrings.notifDoneBody,
    );
  });

  @override
  Future<void> showPaused(FocusSession session) => _guard(() async {
    await _plugin.cancel(id: NotificationIds.focusDone);
    await _plugin.show(
      id: NotificationIds.focusRunning,
      title: _title(session),
      body: FocusStrings.notifPausedBody(session.remaining?.inMinutes ?? 0),
      notificationDetails: NotificationDetails(android: _ongoing()),
    );
  });

  @override
  Future<void> showDone(FocusSession session) => _guard(() async {
    await _plugin.cancel(id: NotificationIds.focusRunning);
    // Same id as the scheduled alarm: replaces it if it already fired,
    // and the pending one is cancelled, so it never shows twice.
    await _plugin.cancel(id: NotificationIds.focusDone);
    await _plugin.show(
      id: NotificationIds.focusDone,
      title: FocusStrings.doneTitle,
      body: FocusStrings.notifDoneBody,
      notificationDetails: _doneDetails,
    );
  });

  @override
  Future<void> clear() => _guard(() async {
    await _plugin.cancel(id: NotificationIds.focusRunning);
    await _plugin.cancel(id: NotificationIds.focusDone);
  });

  /// Notifications are a nice-to-have: the timer works without them.
  Future<void> _guard(Future<void> Function() f) async {
    try {
      if (await _ready()) await f();
    } catch (e) {
      debugPrint('Focus notification failed: $e');
    }
  }
}
