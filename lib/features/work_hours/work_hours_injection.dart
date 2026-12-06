import 'package:get_it/get_it.dart';

import '../notifications/domain/notification_scheduler.dart';
import 'data/local_work_timer_notifier.dart';
import 'data/local_work_timer_store.dart';
import 'data/supabase_work_hours_repository.dart';
import 'domain/work_hours_repository.dart';
import 'domain/work_timer_actions.dart';
import 'domain/work_timer_notifier.dart';
import 'presentation/work_cubit.dart';

/// Client hours (plan v3).
void registerWorkHoursFeature(GetIt sl) {
  sl
    ..registerLazySingleton<WorkHoursRepository>(
      () => SupabaseWorkHoursRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WorkTimerStore>(() => LocalWorkTimerStore(sl()))
    // Resolved late: notifications register after this feature.
    ..registerLazySingleton<WorkTimerNotifier>(() => LocalWorkTimerNotifier(sl()))
    // The notification's stop button while the app runs (no cubit needed).
    ..registerLazySingleton<WorkTimerActions>(
      () => WorkTimerActions(sl(), sl(), notifier: sl(), onLogged: _onLogged(sl)),
    )
    // Shares the actions above, so it follows the notification's buttons.
    ..registerFactory(() => WorkCubit(sl(), sl(), actions: sl()));
}

Future<void> Function(DateTime day) _onLogged(GetIt sl) =>
    (day) => sl<NotificationScheduler>().onDayLogged(day);
