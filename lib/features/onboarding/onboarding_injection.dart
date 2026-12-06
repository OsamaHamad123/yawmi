import 'dart:async';

import 'package:get_it/get_it.dart';

import '../notifications/domain/notification_scheduler.dart';
import '../today/presentation/today_cubit.dart';
import 'data/local_onboarding_repository.dart';
import 'domain/onboarding_repository.dart';
import 'presentation/onboarding_cubit.dart';
import 'presentation/settings/targets_settings_cubit.dart';

void registerOnboardingFeature(GetIt sl) {
  sl
    ..registerLazySingleton<OnboardingRepository>(() => LocalOnboardingRepository(sl()))
    ..registerLazySingleton<OnboardingPrefs>(() => LocalOnboardingPrefs(sl()))
    ..registerFactory<OnboardingCubit>(
      () => OnboardingCubit(repo: sl(), prefs: sl(), profiles: sl(), scheduler: sl()),
    )
    // Settings → "أهدافي": new targets change Today's tiles and the 07:30
    // brief, so re-derive Today and rebuild the notification plan.
    ..registerFactory<TargetsSettingsCubit>(
      () => TargetsSettingsCubit(
        sl(),
        onChanged: () {
          if (sl.isRegistered<NotificationScheduler>()) {
            unawaited(sl<NotificationScheduler>().rescheduleAll());
          }
          if (sl.isRegistered<TodayCubit>()) sl<TodayCubit>().tick();
        },
      ),
    );
}
