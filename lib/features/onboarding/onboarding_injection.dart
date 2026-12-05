import 'package:get_it/get_it.dart';

import 'data/local_onboarding_repository.dart';
import 'domain/onboarding_repository.dart';
import 'presentation/onboarding_cubit.dart';

void registerOnboardingFeature(GetIt sl) {
  sl
    ..registerLazySingleton<OnboardingRepository>(() => LocalOnboardingRepository(sl()))
    ..registerLazySingleton<OnboardingPrefs>(() => LocalOnboardingPrefs(sl()))
    ..registerFactory<OnboardingCubit>(
      () => OnboardingCubit(repo: sl(), prefs: sl(), profiles: sl(), scheduler: sl()),
    );
}
