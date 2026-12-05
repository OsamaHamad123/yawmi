import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import '../../core/time/day_clock.dart';
import '../notifications/data/notification_action_handler.dart';
import 'data/local_prayer_timing_repository.dart';
import 'data/supabase_day_repository.dart';
import 'data/supabase_expense_repository.dart';
import 'domain/day_repository.dart';
import 'domain/expense_repository.dart';
import 'domain/prayer_timing_repository.dart';
import 'presentation/today_cubit.dart';
import 'presentation/today_quick_logs.dart';

/// Registers the today feature's repositories, cubit and quick-log sheets.
void registerTodayFeature(GetIt sl) {
  // Shared: Week/notifications can listen to the same day changes later.
  if (!sl.isRegistered<DayClock>()) {
    sl.registerLazySingleton<DayClock>(DayClock.new, dispose: (c) => c.dispose());
  }
  sl
    ..registerLazySingleton<DayRepository>(
      () => SupabaseDayRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<ExpenseRepository>(
      () => SupabaseExpenseRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<PrayerTimingRepository>(
      () => LocalPrayerTimingRepository(sl()),
    )
    // Lazy singleton (it used to be a factory): the Today page and the
    // shell's quick-log sheets must share one state, otherwise "+1 page"
    // from the (+) button would write the cache but leave the page stale.
    // Resolved lazily, so the notifications feature (registered later)
    // already replaced the scheduler and provides the action handler.
    ..registerLazySingleton<TodayCubit>(
      () => TodayCubit(
        days: sl(),
        expenses: sl(),
        profile: sl(),
        areas: sl(),
        prayers: sl(),
        notifications: sl(),
        timing: sl(),
        dayClock: sl(),
        dayUpdates: sl.isRegistered<NotificationActionHandler>()
            ? sl<NotificationActionHandler>().dayUpdates
            : null,
      ),
      dispose: (c) => c.close(),
    );

  if (sl.isRegistered<QuickLogRegistry>()) {
    registerTodayQuickLogs(sl<QuickLogRegistry>(), () => sl<TodayCubit>());
  }
}
