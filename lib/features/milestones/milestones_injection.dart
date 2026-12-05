import 'package:get_it/get_it.dart';

import '../onboarding/domain/onboarding_repository.dart';
import 'data/local_milestones_repository.dart';
import 'domain/milestones_repository.dart';
import 'presentation/milestones_cubit.dart';

/// Registers gentle milestones (D2): local only, no server table.
void registerMilestonesFeature(GetIt sl) {
  sl
    ..registerLazySingleton<MilestonesRepository>(
      () => LocalMilestonesRepository(
        sl(),
        // Resolved per read: the user may change targets in Settings.
        gymTarget: () =>
            sl.isRegistered<OnboardingPrefs>() ? sl<OnboardingPrefs>().read().gymDaysPerWeek : 3,
      ),
    )
    ..registerFactory(() => MilestonesCubit(sl()));
}
