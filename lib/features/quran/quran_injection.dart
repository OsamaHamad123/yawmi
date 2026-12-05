import 'package:get_it/get_it.dart';

import 'data/supabase_quran_repository.dart';
import 'domain/quran_position_tracker.dart';
import 'domain/quran_repository.dart';
import 'presentation/hifz_cubit.dart';
import 'presentation/khatma_cubit.dart';

/// Registers the Quran position / khatma (F5) and hifz (F6) feature.
/// Needs StatsRepository (pace from cached days), so it registers after
/// the stats feature.
void registerQuranFeature(GetIt sl) {
  sl
    ..registerLazySingleton<QuranRepository>(() => SupabaseQuranRepository(sl(), sl(), sl(), sl()))
    ..registerLazySingleton<QuranPositionTracker>(() => QuranPositionTracker(sl()))
    ..registerFactory(() => KhatmaCubit(sl(), sl(), sl()))
    // param1 = the check-in's week start.
    ..registerFactoryParam<HifzCubit, DateTime, void>(
      (weekStart, _) => HifzCubit(sl(), weekStart: weekStart),
    );
}
