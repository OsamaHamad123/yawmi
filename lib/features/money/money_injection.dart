import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import '../../core/sync/sync_queue.dart';
import 'data/budget_limits_store.dart';
import 'data/supabase_money_repository.dart';
import 'domain/money_repository.dart';
import 'presentation/income_quick_log.dart';
import 'presentation/money_cubit.dart';

/// Registers the money feature's repositories and cubits, and the (+)
/// sheet's "دخل" handler.
void registerMoneyFeature(GetIt sl) {
  sl
    ..registerLazySingleton<MoneyRepository>(
      () => SupabaseMoneyRepository(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<BudgetLimitsStore>(() => BudgetLimitsStore(sl()))
    ..registerFactory(
      () => MoneyCubit(
        sl(),
        profiles: sl(),
        limits: sl(),
        localChanges: sl<SyncQueue>().statusChanges,
      ),
    );
  if (sl.isRegistered<QuickLogRegistry>()) {
    sl<QuickLogRegistry>().register(QuickLogKind.income, openIncomeQuickLog);
  }
}
