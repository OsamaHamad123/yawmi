import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/l10n/strings_ar.dart';
import '../../notifications/domain/notification_ids.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../domain/work_timer_notifier.dart';

/// flutter_local_notifications implementation of [WorkTimerNotifier].
///
/// The stop button has no `showsUserInterface`, so Android hands it to
/// `onNotificationActionInBackground` (a background isolate) and the app
/// never opens. See `stopWorkFromBackground`.
class LocalWorkTimerNotifier implements WorkTimerNotifier {
  LocalWorkTimerNotifier(this._scheduler, {FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Its init() initializes the plugin with the app's background action
  /// callback; a second initialize() here could replace it.
  final NotificationScheduler _scheduler;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _channel = false;

  /// The stop button's action id.
  static const stopActionId = 'work.stop';

  /// The "still working?" check fires this long after the start.
  static const checkAfter = Duration(hours: 2);

  static const icon = '@drawable/ic_stat_daab';
  static const _brand = Color(0xFF3B3F9E);
  static const _channelId = 'work_running';

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const _stop = AndroidNotificationAction(stopActionId, WorkStrings.notifStop);

  /// Low importance: silent, no sound on every re-show.
  static AndroidNotificationDetails _details({DateTime? since, bool ongoing = true}) =>
      AndroidNotificationDetails(
        _channelId,
        WorkStrings.channelRunning,
        channelDescription: WorkStrings.channelRunningDesc,
        importance: ongoing ? Importance.low : Importance.defaultImportance,
        priority: ongoing ? Priority.low : Priority.defaultPriority,
        icon: icon,
        color: _brand,
        ongoing: ongoing,
        autoCancel: !ongoing,
        onlyAlertOnce: true,
        silent: ongoing,
        category: AndroidNotificationCategory.progress,
        // Counts up from the start, drawn by Android itself.
        showWhen: since != null,
        when: since?.millisecondsSinceEpoch,
        usesChronometer: since != null,
        actions: const [_stop],
      );

  Future<bool> _ready() async {
    if (!_supported) return false;
    await _scheduler.init();
    if (!_channel) {
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          WorkStrings.channelRunning,
          description: WorkStrings.channelRunningDesc,
          playSound: false,
          enableVibration: false,
        ),
      );
      _channel = true;
    }
    return true;
  }

  @override
  Future<void> showRunning({required String client, required DateTime startedAt}) =>
      _guard(() async {
        final title = WorkStrings.notifRunningTitle(client.isEmpty ? WorkStrings.title : client);
        await _plugin.show(
          id: NotificationIds.workRunning,
          title: title,
          body: WorkStrings.notifRunningBody,
          notificationDetails: NotificationDetails(android: _details(since: startedAt)),
        );
        final check = startedAt.add(checkAfter);
        await _plugin.cancel(id: NotificationIds.workCheck);
        if (check.isBefore(DateTime.now())) return;
        await _plugin.zonedSchedule(
          id: NotificationIds.workCheck,
          scheduledDate: tz.TZDateTime.from(check, tz.local),
          notificationDetails: NotificationDetails(android: _details(ongoing: false)),
          // A nudge, not an alarm: a few minutes late in Doze is fine.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: WorkStrings.notifCheckTitle(client.isEmpty ? WorkStrings.title : client),
          body: WorkStrings.notifCheckBody,
        );
      });

  @override
  Future<void> clear() => _guard(() async {
    await _plugin.cancel(id: NotificationIds.workRunning);
    await _plugin.cancel(id: NotificationIds.workCheck);
  });

  @override
  Future<void> showSaved(int minutes) => _guard(() => _showSaved(_plugin, minutes));

  static Future<void> _showSaved(FlutterLocalNotificationsPlugin plugin, int minutes) =>
      plugin.show(
        id: NotificationIds.workRunning,
        title: WorkStrings.notifSaved(minutes),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            WorkStrings.channelRunning,
            channelDescription: WorkStrings.channelRunningDesc,
            importance: Importance.low,
            priority: Priority.low,
            icon: icon,
            color: _brand,
            silent: true,
            // Gone by itself after a few seconds.
            timeoutAfter: 6000,
          ),
        ),
      );

  /// Background isolate, app not running: cancel the check and confirm.
  /// The ongoing one is already gone (the action cancels its notification).
  static Future<void> finishInBackground(
    FlutterLocalNotificationsPlugin plugin, {
    required int? minutes,
  }) async {
    await plugin.cancel(id: NotificationIds.workCheck);
    if (minutes != null) await _showSaved(plugin, minutes);
  }

  /// Notifications are a nice-to-have: the timer works without them.
  Future<void> _guard(Future<void> Function() f) async {
    try {
      if (await _ready()) await f();
    } catch (e) {
      debugPrint('Work timer notification failed: $e');
    }
  }
}
