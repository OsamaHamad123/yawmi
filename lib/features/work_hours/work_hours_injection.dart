import 'package:get_it/get_it.dart';

import '../notifications/domain/notification_scheduler.dart';
import 'data/local_work_timer_store.dart';
import 'data/supabase_work_hours_repository.dart';
import 'domain/work_hours_repository.dart';
import 'presentation/work_cubit.dart';

/// Client hours (plan v3).
void registerWorkHoursFeature(GetIt sl) {
  sl
    ..registerLazySingleton<WorkHoursRepository>(
      () => SupabaseWorkHoursRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WorkTimerStore>(() => LocalWorkTimerStore(sl()))
    ..registerFactory(
      () => WorkCubit(
        sl(),
        sl(),
        // Resolved late: notifications register after this feature.
        onLogged: (day) => sl<NotificationScheduler>().onDayLogged(day),
      ),
    );
}
