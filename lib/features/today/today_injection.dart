import 'package:get_it/get_it.dart';

import '../../core/time/day_clock.dart';
import 'data/supabase_day_repository.dart';
import 'data/supabase_expense_repository.dart';
import 'domain/day_repository.dart';
import 'domain/expense_repository.dart';
import 'presentation/today_cubit.dart';

/// Registers the today feature's repositories and cubits.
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
    // Factory: a fresh cubit per page; the NotificationScheduler is resolved
    // at creation time, so the notifications feature can replace the noop.
    ..registerFactory<TodayCubit>(
      () => TodayCubit(
        days: sl(),
        expenses: sl(),
        profile: sl(),
        areas: sl(),
        prayers: sl(),
        notifications: sl(),
        dayClock: sl(),
      ),
    );
}
