import 'package:get_it/get_it.dart';

import 'data/supabase_reviews_repository.dart';
import 'data/supabase_tasks_repository.dart';
import 'domain/cached_open_tasks_counter.dart';
import 'domain/open_tasks_counter.dart';
import 'domain/reviews_repository.dart';
import 'domain/tasks_repository.dart';
import 'presentation/week_cubit.dart';

/// Registers the week feature's repositories and cubits.
/// RoadmapRepository comes from the roadmap feature (registered right after
/// this; GetIt resolves lazily so the order does not matter).
void registerWeekFeature(GetIt sl) {
  sl
    ..registerLazySingleton<TasksRepository>(() => SupabaseTasksRepository(sl(), sl(), sl(), sl()))
    ..registerLazySingleton<ReviewsRepository>(() => SupabaseReviewsRepository(sl(), sl(), sl()))
    ..registerLazySingleton<OpenTasksCounter>(() => CachedOpenTasksCounter(sl(), sl(), sl(), sl()))
    ..registerFactory<WeekCubit>(() => WeekCubit(sl(), sl(), sl(), sl(), sl()));
}
