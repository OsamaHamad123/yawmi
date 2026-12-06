import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/background/background_store.dart';
import '../../../core/background/main_isolate_bridge.dart';
import '../../home_widget/background/home_widget_background.dart';
import '../../work_hours/background/work_timer_background.dart';
import '../../work_hours/data/local_work_timer_notifier.dart';
import '../data/local_notification_scheduler.dart';
import '../data/prayer_mark_store.dart';
import '../domain/day_action.dart';
import '../domain/notification_ids.dart';
import '../domain/prayer_action.dart';
import '../domain/reminder_action.dart';

/// Messages the background isolates send to the app (MainIsolateBridge).
abstract final class NotificationMessages {
  static const type = 'type';
  static const reschedule = 'notif.reschedule';
  static const prayerDone = 'notif.prayer_done';
  static const mark = 'mark';
  static const dayAction = 'notif.day_action';
  static const action = 'action';
}

/// Daily WorkManager job: rebuild the next 7 days of notifications.
/// If the app is running, its own scheduler does it (it also knows today's
/// open-task count); otherwise we do it from the cache.
Future<bool> rescheduleNotificationsInBackground() async {
  if (await MainIsolateBridge.send({NotificationMessages.type: NotificationMessages.reschedule})) {
    return true;
  }
  return BackgroundStore.run((store) async {
    await LocalNotificationScheduler.background(store).rescheduleAll();
    return true;
  });
}

/// Logs [mark] from a background isolate: the running app does it if it
/// answers the bridge, otherwise we write the cache (synced on next start).
/// Shared by the notification button and the home-screen widget.
Future<void> markPrayerFromBackground(PrayerMark mark) async {
  final handled = await MainIsolateBridge.send({
    NotificationMessages.type: NotificationMessages.prayerDone,
    NotificationMessages.mark: mark.toJson(),
  });
  if (handled) return;
  await BackgroundStore.run((store) async {
    await PrayerMarkStore(store).markInCache(mark);
    final scheduler = LocalNotificationScheduler.background(store);
    await scheduler.init();
    await scheduler.onDayLogged(mark.date);
  });
}

/// Logs any [DayAction] from a background isolate, like
/// [markPrayerFromBackground]. Returns what was written: the settled action
/// when we wrote the cache; [action] itself when the running app took it
/// (it refreshes Today and the widget on its own); null = nothing to do.
Future<DayAction?> applyDayActionFromBackground(DayAction action) async {
  final handled = await MainIsolateBridge.send({
    NotificationMessages.type: NotificationMessages.dayAction,
    NotificationMessages.action: action.toJson(),
  });
  if (handled) return action;
  return BackgroundStore.run((store) async {
    final scheduler = LocalNotificationScheduler.background(store);
    final times = action is PrayedLatest ? scheduler.prayerTimesFor(action.date) : null;
    final settled = await PrayerMarkStore(store).applyInCache(action, times: times);
    if (settled == null) return null;
    await scheduler.init();
    await scheduler.onDayLogged(settled.date);
    return settled;
  });
}

/// The reminder buttons ("رايح أنام", "+صفحة", "صلّيت" on the nudge).
Future<void> _onReminderAction(ReminderAction kind, NotificationResponse response) async {
  // The nudge's id is its date: a tap the next morning still logs there.
  final action = kind.toDayAction(
    DateTime.now(),
    day: NotificationIds.logReminderDate(response.id),
  );
  try {
    final done = await applyDayActionFromBackground(action);
    if (done != null) await HomeWidgetBackground.showDayAction(done);
  } catch (e) {
    debugPrint('Reminder action ${kind.name} failed: $e');
  }
}

/// flutter_local_notifications calls this in a background isolate for every
/// action button without `showsUserInterface`, whether or not the app runs.
@pragma('vm:entry-point')
Future<void> onNotificationActionInBackground(NotificationResponse response) async {
  if (response.actionId == LocalWorkTimerNotifier.stopActionId) {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(LocalWorkTimerNotifier.icon),
        ),
        onDidReceiveBackgroundNotificationResponse: onNotificationActionInBackground,
      );
      await stopWorkFromBackground(plugin);
    } catch (e) {
      debugPrint('Work stop action failed: $e');
    }
    return;
  }
  if (ReminderAction.byId(response.actionId) case final kind?) {
    return _onReminderAction(kind, response);
  }
  if (response.actionId != PrayerAction.doneActionId) return;
  final mark = PrayerAction.parse(response.payload);
  if (mark == null) return;
  try {
    await markPrayerFromBackground(mark);
    await HomeWidgetBackground.showPrayerMarked(mark);
  } catch (e) {
    debugPrint('Prayer action failed: $e');
    final id = response.id;
    if (id == null) return;
    try {
      await LocalNotificationScheduler.showMarkFailed(id, mark);
    } catch (_) {}
  }
}
