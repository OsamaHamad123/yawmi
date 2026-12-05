import 'package:get_it/get_it.dart';

import 'data/supabase_custom_habits_repository.dart';
import 'domain/custom_habits_repository.dart';
import 'presentation/custom_habits_cubit.dart';

/// Registers custom yes/no habits (B12): repository + a cubit per screen
/// (Today tiles, Settings section, Stats card each own one).
void registerHabitsFeature(GetIt sl) {
  sl
    ..registerLazySingleton<CustomHabitsRepository>(
      () => SupabaseCustomHabitsRepository(sl(), sl(), sl(), sl()),
    )
    ..registerFactory(() => CustomHabitsCubit(sl()));
}
