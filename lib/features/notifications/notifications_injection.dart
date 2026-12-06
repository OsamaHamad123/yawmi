import 'package:get_it/get_it.dart';

import '../work_hours/data/local_work_timer_notifier.dart';
import '../work_hours/domain/work_timer_actions.dart';
import 'data/anti_nag_store.dart';
import 'data/local_notification_scheduler.dart';
import 'data/notification_action_handler.dart';
import 'domain/notification_scheduler.dart';
import 'notifications_lifecycle.dart';
import 'presentation/anti_nag_cubit.dart';

/// Registers the notifications feature's services.
void registerNotificationsFeature(GetIt sl) {
  sl
    // Reads optional services lazily, e.g. OpenTasksCounter only if the week
    // feature exists, so it takes the locator itself.
    ..registerLazySingleton<NotificationScheduler>(() => LocalNotificationScheduler.fromLocator(sl))
    ..registerLazySingleton<NotificationActionHandler>(
      () => NotificationActionHandler(
        days: sl(),
        scheduler: sl(),
        store: sl(),
        // Same prayer times the plan uses (the nudge's "صلّيت" button).
        prayerTimes: (day) => switch (sl<NotificationScheduler>()) {
          final LocalNotificationScheduler s => s.prayerTimesFor(day),
          _ => null,
        },
        onWorkAction: (id, at) async {
          if (!sl.isRegistered<WorkTimerActions>()) return;
          final work = sl<WorkTimerActions>();
          await switch (id) {
            LocalWorkTimerNotifier.stopActionId => work.stop(at: at, confirm: true),
            LocalWorkTimerNotifier.pauseActionId => work.pause(),
            LocalWorkTimerNotifier.resumeActionId => work.resume(),
            _ => Future<void>.value(),
          };
        },
      ),
    )
    ..registerLazySingleton<NotificationsLifecycle>(
      () => NotificationsLifecycle(scheduler: sl(), actions: sl(), auth: sl(), profile: sl()),
    )
    // L5 "نخففه؟". DayRepository / ShutdownLog come from the today feature
    // (resolved lazily, on first use).
    ..registerLazySingleton<AntiNagCubit>(
      () => AntiNagCubit(
        store: sl(),
        nags: AntiNagStore(sl()),
        scheduler: sl(),
        days: sl(),
        shutdown: sl(),
      ),
      dispose: (c) => c.close(),
    );
}
