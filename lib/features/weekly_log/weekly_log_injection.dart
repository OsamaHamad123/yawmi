import 'package:get_it/get_it.dart';

import 'data/supabase_weekly_log_repository.dart';
import 'domain/weekly_log_repository.dart';
import 'presentation/weekly_log_cubit.dart';

/// Area counters (K1), wins (K5), body check-ins (G3). The check-in cubit
/// (week feature) gets the repository through `sl` too.
void registerWeeklyLogFeature(GetIt sl) {
  sl
    ..registerLazySingleton<WeeklyLogRepository>(
      () => SupabaseWeeklyLogRepository(sl(), sl(), sl(), sl()),
    )
    ..registerFactory<WeeklyLogCubit>(() => WeeklyLogCubit(sl(), sl(), sl()));
}
