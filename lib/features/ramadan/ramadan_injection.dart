import 'dart:async';

import 'package:get_it/get_it.dart';

import '../notifications/domain/notification_scheduler.dart';
import '../today/presentation/today_cubit.dart';
import 'presentation/ramadan_settings_cubit.dart';

/// Registers the Hijri date / Ramadan mode settings (F3, F4). Today and the
/// notification planner read [RamadanPrefs] straight from the LocalStore.
void registerRamadanFeature(GetIt sl) {
  sl.registerFactory<RamadanSettingsCubit>(
    () => RamadanSettingsCubit(
      sl(),
      // A new offset/mode changes the suhoor reminders, the Maghrib title
      // and Today's header + card: rebuild the plan and re-derive Today.
      onChanged: () {
        if (sl.isRegistered<NotificationScheduler>()) {
          unawaited(sl<NotificationScheduler>().rescheduleAll());
        }
        if (sl.isRegistered<TodayCubit>()) sl<TodayCubit>().tick();
      },
    ),
  );
}
