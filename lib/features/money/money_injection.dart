import 'package:get_it/get_it.dart';

import 'data/supabase_money_repository.dart';
import 'domain/money_repository.dart';
import 'presentation/money_cubit.dart';

/// Registers the money feature's repositories and cubits.
void registerMoneyFeature(GetIt sl) {
  sl
    ..registerLazySingleton<MoneyRepository>(
      () => SupabaseMoneyRepository(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerFactory(() => MoneyCubit(sl()));
}
