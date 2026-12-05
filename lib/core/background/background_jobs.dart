import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../../features/notifications/background/notifications_background.dart';

/// Periodic background work (Android WorkManager via `workmanager`).
///
/// Today there's one job: rebuild the next 7 days of notifications once a
/// day, so prayer and reminder alarms keep coming even if the app isn't
/// opened for a week. WorkManager persists the job across reboots and app
/// updates by itself; the alarms already scheduled are re-armed after boot
/// by flutter_local_notifications' boot receiver (AndroidManifest.xml).
abstract final class BackgroundJobs {
  static const rescheduleTask = 'daab.reschedule_notifications';
  static const _dailyUniqueName = 'daab.daily_reschedule';

  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Call once from the main isolate after startup. Idempotent: `update`
  /// keeps the existing job's timing instead of restarting the 24h period.
  static Future<void> init() async {
    if (!_supported) return;
    try {
      await Workmanager().initialize(callbackDispatcher);
      await Workmanager().registerPeriodicTask(
        _dailyUniqueName,
        rescheduleTask,
        frequency: const Duration(hours: 24),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } catch (e) {
      // Background refresh is a safety net, never a reason to crash startup.
      debugPrint('BackgroundJobs.init failed: $e');
    }
  }
}

/// Entry point of the WorkManager background isolate. Must stay top-level
/// and annotated so release (AOT) builds keep it.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      return switch (task) {
        BackgroundJobs.rescheduleTask => await rescheduleNotificationsInBackground(),
        _ => true, // Unknown/old task names: report success, don't retry.
      };
    } catch (e) {
      debugPrint('Background task $task failed: $e');
      return false; // WorkManager retries with backoff.
    }
  });
}
