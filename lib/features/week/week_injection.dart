import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import 'data/supabase_ai_review_service.dart';
import 'data/supabase_reviews_repository.dart';
import 'data/supabase_tasks_repository.dart';
import 'data/supabase_week_focus_repository.dart';
import 'domain/ai_review_service.dart';
import 'domain/cached_open_tasks_counter.dart';
import 'domain/open_tasks_counter.dart';
import 'domain/open_week_titles.dart';
import 'domain/reviews_repository.dart';
import 'domain/tasks_repository.dart';
import 'domain/week_focus_repository.dart';
import 'presentation/checkin/checkin_cubit.dart';
import 'presentation/week_cubit.dart';
import 'presentation/widgets/quick_add_task.dart';

/// Registers the week feature's repositories and cubits.
/// RoadmapRepository comes from the roadmap feature and StatsRepository
/// (read-only `days`) from the stats feature; GetIt resolves lazily so the
/// registration order does not matter.
void registerWeekFeature(GetIt sl) {
  sl
    ..registerLazySingleton<TasksRepository>(() => SupabaseTasksRepository(sl(), sl(), sl(), sl()))
    ..registerLazySingleton<ReviewsRepository>(
      () => SupabaseReviewsRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WeekFocusRepository>(
      () => SupabaseWeekFocusRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<CachedOpenTasksCounter>(
      () => CachedOpenTasksCounter(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<OpenTasksCounter>(() => sl<CachedOpenTasksCounter>())
    ..registerLazySingleton<OpenWeekTitles>(() => sl<CachedOpenTasksCounter>())
    ..registerLazySingleton<AiReviewService>(() => SupabaseAiReviewService(sl()))
    ..registerFactory<WeekCubit>(
      () => WeekCubit(
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        focus: sl(),
        // The demo build unregisters it: no button there.
        ai: sl.isRegistered<AiReviewService>() ? sl() : null,
      ),
    )
    ..registerFactory<CheckinCubit>(
      () => CheckinCubit(sl(), sl(), sl(), sl(), sl(), log: sl(), plan: sl(), tasks: sl()),
    );

  // (+) → "مهمة" opens the add-task sheet right where you are.
  if (sl.isRegistered<QuickLogRegistry>()) {
    sl<QuickLogRegistry>().register(
      QuickLogKind.task,
      (context, _) => quickAddTask(context, tasks: sl(), profile: sl(), areas: sl()),
    );
  }
}
