import 'package:get_it/get_it.dart';

import '../onboarding/domain/onboarding_repository.dart';
import 'data/local_comeback_repository.dart';
import 'domain/comeback_repository.dart';
import 'presentation/comeback_cubit.dart';

/// Registers the comeback flow (D3): local only, no server table.
void registerComebackFeature(GetIt sl) {
  sl
    ..registerLazySingleton<ComebackRepository>(
      () => LocalComebackRepository(
        sl(),
        // Resolved per read: the user may change targets in Settings.
        targets: () {
          if (!sl.isRegistered<OnboardingPrefs>()) return (quranPages: 5, gymDays: 3);
          final t = sl<OnboardingPrefs>().read();
          return (quranPages: t.quranPagesPerDay, gymDays: t.gymDaysPerWeek);
        },
      ),
    )
    ..registerFactory(() => ComebackCubit(sl()));
}
