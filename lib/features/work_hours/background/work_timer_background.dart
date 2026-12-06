import '../../../core/background/background_store.dart';
import '../../../core/background/main_isolate_bridge.dart';
import '../../../core/storage/local_store.dart';
import '../../notifications/data/local_notification_scheduler.dart';
import '../data/local_work_timer_notifier.dart';
import '../data/local_work_timer_store.dart';
import '../data/supabase_work_hours_repository.dart';
import '../domain/work_client.dart';
import '../domain/work_summary.dart';

/// Bridge message of the notification's buttons.
abstract final class WorkTimerMessages {
  static const type = 'type';
  static const action = 'work.action';

  /// One of [LocalWorkTimerNotifier.actionIds].
  static const id = 'id';
  static const at = 'at';
}

/// A work timer button ("استراحة", "كمّل", "وقّف وسجّل") from a background
/// isolate.
///
/// App running: it does the work itself (one Hive writer). App closed:
/// we change the timer in the settings box and the notification here.
/// A stop only notes the time: Supabase isn't set up in this isolate, so
/// the session is saved and synced on the next app start
/// (`WorkTimerActions.settle`), sized from that stop time.
Future<void> workActionFromBackground(String actionId) async {
  final at = DateTime.now();
  final handled = await MainIsolateBridge.send({
    WorkTimerMessages.type: WorkTimerMessages.action,
    WorkTimerMessages.id: actionId,
    WorkTimerMessages.at: at.toUtc().toIso8601String(),
  });
  if (handled) return;
  await BackgroundStore.run((store) async {
    final timer = LocalWorkTimerStore(store);
    final t = timer.read();
    if (t == null || timer.stoppedAt() != null) return;
    final notifier = LocalWorkTimerNotifier(
      LocalNotificationScheduler.background(store),
      inBackground: true,
    );
    final client = _clientName(store, t.clientId);
    switch (actionId) {
      case LocalWorkTimerNotifier.stopActionId:
        final end = timer.pausedAt() ?? at;
        await timer.markStopped(end);
        await notifier.clear();
        await notifier.showSaved(
          WorkSummary.timerMinutes(t.startedAt, end),
          capped: end.difference(t.startedAt).inMinutes > WorkSummary.timerCapMinutes,
        );
      case LocalWorkTimerNotifier.pauseActionId:
        await timer.pause(at);
        await notifier.showPaused(
          client: client,
          minutes: WorkSummary.timerMinutes(t.startedAt, at),
        );
      case LocalWorkTimerNotifier.resumeActionId:
        await timer.resume(at);
        final resumed = timer.read();
        if (resumed != null) {
          await notifier.showRunning(client: client, startedAt: resumed.startedAt);
        }
    }
  });
}

String _clientName(LocalStore store, String id) {
  for (final c in store.values(SupabaseWorkHoursRepository.clientsTable).map(WorkClient.fromJson)) {
    if (c.id == id) return c.name;
  }
  return '';
}
