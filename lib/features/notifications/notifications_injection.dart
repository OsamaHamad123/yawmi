import 'package:get_it/get_it.dart';

import 'data/local_notification_scheduler.dart';
import 'data/notification_action_handler.dart';
import 'domain/notification_scheduler.dart';
import 'notifications_lifecycle.dart';

/// Registers the notifications feature's services.
void registerNotificationsFeature(GetIt sl) {
  sl
    // Reads optional services lazily, e.g. OpenTasksCounter only if the week
    // feature exists, so it takes the locator itself.
    ..registerLazySingleton<NotificationScheduler>(
      () => LocalNotificationScheduler.fromLocator(sl),
    )
    ..registerLazySingleton<NotificationActionHandler>(
      () => NotificationActionHandler(days: sl(), scheduler: sl(), store: sl()),
    )
    ..registerLazySingleton<NotificationsLifecycle>(
      () => NotificationsLifecycle(scheduler: sl(), actions: sl(), auth: sl(), profile: sl()),
    );
}
