import 'package:get_it/get_it.dart';

import '../../core/sync/sync_queue.dart';
import 'data/supabase_stats_repository.dart';
import 'domain/stats_repository.dart';
import 'presentation/stats_cubit.dart';

/// Registers the stats feature's repositories and cubits.
void registerStatsFeature(GetIt sl) {
  sl
    ..registerLazySingleton<StatsRepository>(
      () => SupabaseStatsRepository(sl(), sl(), sl()),
    )
    ..registerFactory(
      () => StatsCubit(sl(), localChanges: sl<SyncQueue>().statusChanges),
    );
}
