import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/background/background_store.dart';
import '../../../core/background/main_isolate_bridge.dart';
import '../data/local_work_timer_notifier.dart';
import '../data/local_work_timer_store.dart';
import '../domain/work_summary.dart';

/// Bridge message of the notification's stop button.
abstract final class WorkTimerMessages {
  static const type = 'type';
  static const stop = 'work.stop';
  static const at = 'at';
}

/// The notification's "وقّف وسجّل", from a background isolate.
///
/// App running: it saves the session itself (one Hive writer). App closed:
/// we only note the stop time; Supabase isn't set up in this isolate, so
/// the session is saved and synced on the next app start
/// (`WorkTimerActions.settle`), dated and sized from that stop time.
Future<void> stopWorkFromBackground(FlutterLocalNotificationsPlugin plugin) async {
  final at = DateTime.now();
  final handled = await MainIsolateBridge.send({
    WorkTimerMessages.type: WorkTimerMessages.stop,
    WorkTimerMessages.at: at.toUtc().toIso8601String(),
  });
  if (handled) return;
  final minutes = await BackgroundStore.run((store) async {
    final timer = LocalWorkTimerStore(store);
    final t = timer.read();
    if (t == null || timer.stoppedAt() != null) return null;
    await timer.markStopped(at);
    return WorkSummary.timerMinutes(t.startedAt, at);
  });
  await LocalWorkTimerNotifier.finishInBackground(plugin, minutes: minutes);
}
