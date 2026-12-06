import 'package:get_it/get_it.dart';

import '../notifications/domain/notification_scheduler.dart';
import 'data/device_zone.dart';
import 'presentation/prayer_prefs_cubit.dart';
import 'presentation/travel_prompt_cubit.dart';

/// Prayer place / method settings and Today's "مسافر؟" prompt (WS5).
/// The method itself is read by `PrayerTimesService.fromStore` (core DI).
void registerPrayerFeature(GetIt sl) {
  NotificationScheduler? scheduler() =>
      sl.isRegistered<NotificationScheduler>() ? sl<NotificationScheduler>() : null;
  sl
    ..registerLazySingleton<ZoneInfo>(SystemZoneInfo.new)
    ..registerFactory(() => PrayerPrefsCubit(sl(), scheduler()))
    ..registerFactory(() => TravelPromptCubit(sl(), sl(), sl(), scheduler: scheduler()));
}
