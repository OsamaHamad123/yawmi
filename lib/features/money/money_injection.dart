import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import '../../core/storage/local_store.dart';
import '../notifications/domain/notification_scheduler.dart';
import 'data/allocation_settings_store.dart';
import 'data/budget_limits_store.dart';
import 'data/local_expense_sheet_prefs.dart';
import 'data/local_receivable_reminders.dart';
import 'data/supabase_money_plan_repository.dart';
import 'data/supabase_money_repository.dart';
import 'domain/expense_quick_picks.dart';
import 'domain/money_plan_repository.dart';
import 'domain/money_repository.dart';
import 'domain/receivable_reminders.dart';
import 'presentation/expense_categories_cubit.dart';
import 'presentation/income_quick_log.dart';
import 'presentation/money_cubit.dart';
import 'presentation/money_plan_cubit.dart';
import 'presentation/widgets/money_format.dart';

/// Registers the money feature's repositories and cubits, and the (+)
/// sheet's "دخل" handler.
void registerMoneyFeature(GetIt sl) {
  sl
    ..registerLazySingleton<MoneyRepository>(
      () => SupabaseMoneyRepository(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<MoneyPlanRepository>(
      () => SupabaseMoneyPlanRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<BudgetLimitsStore>(() => BudgetLimitsStore(sl()))
    ..registerLazySingleton<AllocationSettingsStore>(() => AllocationSettingsStore(sl()))
    // The notifications scheduler owns plugin + time-zone init; resolved
    // lazily because that feature registers after this one.
    ..registerLazySingleton<ReceivableReminders>(
      () => LocalReceivableReminders(ensureReady: () => sl<NotificationScheduler>().init()),
    )
    ..registerFactory(() => MoneyCubit(sl(), profiles: sl(), limits: sl(), allocation: sl()))
    ..registerFactory(() => MoneyPlanCubit(sl(), sl(), reminders: sl()))
    // Smarter expense sheet: usual buttons, categories by use, last
    // currency, custom labels (all device-only).
    ..registerLazySingleton<ExpenseSheetPrefs>(() => LocalExpenseSheetPrefs(sl()))
    ..registerFactory(() => ExpenseQuickPicks(sl(), sl()))
    ..registerFactory(() => ExpenseCategoriesCubit(sl()));
  // The store's boxes are already open (main awaits init before DI).
  if (sl.isRegistered<LocalStore>()) {
    MoneyFormat.labels = LocalExpenseSheetPrefs(sl()).categories();
  }
  if (sl.isRegistered<QuickLogRegistry>()) {
    sl<QuickLogRegistry>().register(QuickLogKind.income, openIncomeQuickLog);
  }
}
