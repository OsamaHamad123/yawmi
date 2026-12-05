import 'package:get_it/get_it.dart';

import '../money/domain/money_repository.dart';
import '../stats/personal_targets_di.dart';
import '../weekly_log/domain/weekly_log_repository.dart';
import 'data/supabase_monthly_review_repository.dart';
import 'domain/monthly_review_repository.dart';
import 'presentation/monthly_review_cubit.dart';

/// I4 monthly review. Register after stats, money and weekly_log (it reads
/// their repositories; the optional ones are looked up lazily).
void registerMonthlyReviewFeature(GetIt sl) {
  sl
    ..registerLazySingleton<MonthlyReviewRepository>(
      () => SupabaseMonthlyReviewRepository(sl(), sl(), sl(), sl()),
    )
    ..registerFactory<MonthlyReviewCubit>(
      () => MonthlyReviewCubit(
        sl(),
        sl(),
        sl(),
        sl(),
        money: sl.isRegistered<MoneyRepository>() ? sl<MoneyRepository>() : null,
        log: sl.isRegistered<WeeklyLogRepository>() ? sl<WeeklyLogRepository>() : null,
        targets: () => readPersonalTargets(sl),
      ),
    );
}
