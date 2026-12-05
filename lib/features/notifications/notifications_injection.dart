import 'package:get_it/get_it.dart';
import 'domain/notification_scheduler.dart';

/// Registers the notifications feature's repositories and cubits.
void registerNotificationsFeature(GetIt sl) {
  sl.registerLazySingleton<NotificationScheduler>(NoopNotificationScheduler.new);
}
