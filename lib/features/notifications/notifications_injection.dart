import 'package:get_it/get_it.dart';

import 'data/local_notification_scheduler.dart';
import 'domain/notification_scheduler.dart';

/// Registers the notifications feature's repositories and cubits.
void registerNotificationsFeature(GetIt sl) {
  // Takes the locator itself (not resolved deps) because it reads optional
  // services lazily, e.g. OpenTasksCounter only if the week feature exists.
  sl.registerLazySingleton<NotificationScheduler>(() => LocalNotificationScheduler(sl));
}
