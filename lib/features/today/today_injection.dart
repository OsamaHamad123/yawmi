import 'package:get_it/get_it.dart';

import 'data/supabase_day_repository.dart';
import 'data/supabase_expense_repository.dart';
import 'domain/day_repository.dart';
import 'domain/expense_repository.dart';
import 'presentation/today_cubit.dart';

/// Registers the today feature's repositories and cubits.
void registerTodayFeature(GetIt sl) {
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
      ),
    );
}
