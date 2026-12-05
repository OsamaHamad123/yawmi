import 'package:get_it/get_it.dart';

import '../money/domain/money_repository.dart';
import '../stats/personal_targets_di.dart';
import 'presentation/insights_cubit.dart';

/// I5 rule-based insights. Reads the stats (`days`) and money caches.
void registerInsightsFeature(GetIt sl) {
  sl.registerFactory<InsightsCubit>(
    () => InsightsCubit(
      sl(),
      money: sl.isRegistered<MoneyRepository>() ? sl<MoneyRepository>() : null,
      targets: () => readPersonalTargets(sl),
    ),
  );
}
