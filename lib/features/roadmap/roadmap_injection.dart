import 'package:get_it/get_it.dart';

import 'data/supabase_roadmap_repository.dart';
import 'domain/roadmap_repository.dart';
import 'presentation/roadmap_cubit.dart';

/// Registers the roadmap feature's repositories and cubits.
void registerRoadmapFeature(GetIt sl) {
  sl
    ..registerLazySingleton<RoadmapRepository>(
      () => SupabaseRoadmapRepository(sl(), sl(), sl(), sl()),
    )
    ..registerFactory<RoadmapCubit>(() => RoadmapCubit(sl(), sl(), sl()));
}
