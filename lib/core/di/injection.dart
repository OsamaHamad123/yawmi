import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/account/account_injection.dart';
import '../../features/ai/ai_injection.dart';
import '../../features/app_lock/app_lock_injection.dart';
import '../../features/auth/data/supabase_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/backup/backup_injection.dart';
import '../../features/catch_up/catch_up_injection.dart';
import '../../features/comeback/comeback_injection.dart';
import '../../features/export/export_injection.dart';
import '../../features/focus/focus_injection.dart';
import '../../features/habits/habits_injection.dart';
import '../../features/home_widget/home_widget_injection.dart';
import '../../features/insights/insights_injection.dart';
import '../../features/milestones/milestones_injection.dart';
import '../../features/money/money_injection.dart';
import '../../features/monthly_review/monthly_review_injection.dart';
import '../../features/notifications/notifications_injection.dart';
import '../../features/onboarding/onboarding_injection.dart';
import '../../features/prayer/prayer_injection.dart';
import '../../features/profile/data/supabase_profile_repository.dart';
import '../../features/profile/domain/profile_repository.dart';
import '../../features/quick_entry/quick_entry_injection.dart';
import '../../features/quran/quran_injection.dart';
import '../../features/ramadan/ramadan_injection.dart';
import '../../features/roadmap/roadmap_injection.dart';
import '../../features/settings/settings_injection.dart';
import '../../features/stats/stats_injection.dart';
import '../../features/today/today_injection.dart';
import '../../features/wake_detect/wake_detect_injection.dart';
import '../../features/week/week_injection.dart';
import '../../features/weekly_log/weekly_log_injection.dart';
import '../../features/work_hours/work_hours_injection.dart';
import '../../features/year_heatmap/year_heatmap_injection.dart';
import '../prayer/prayer_times_service.dart';
import '../program/areas_repository.dart';
import '../router/quick_log.dart';
import '../router/shell/sync_indicator.dart';
import '../storage/local_store.dart';
import '../sync/sync_queue.dart';

/// Service locator. Widgets read cubits via `sl<T>()` inside BlocProvider.
final sl = GetIt.instance;

/// Registers shared services, then lets every feature register its own.
/// [store] is passed in already initialised (its boxes are opened in main).
void configureDependencies({required LocalStore store, required SupabaseClient client}) {
  sl
    ..registerSingleton<LocalStore>(store)
    ..registerSingleton<SupabaseClient>(client)
    ..registerLazySingleton<SyncQueue>(() => SyncQueue(sl(), sl()))
    ..registerLazySingleton<PrayerTimesService>(() => PrayerTimesService.fromStore(sl()))
    ..registerLazySingleton<AuthRepository>(() => SupabaseAuthRepository(sl()))
    ..registerLazySingleton<ProfileRepository>(() => SupabaseProfileRepository(sl(), sl(), sl()))
    ..registerLazySingleton<AreasRepository>(() => SupabaseAreasRepository(sl(), sl()))
    // App shell: the (+) / deep-link extension point and the sync badge feed.
    ..registerLazySingleton<QuickLogRegistry>(QuickLogRegistry.new)
    ..registerLazySingleton<PendingQuickLog>(PendingQuickLog.new)
    ..registerLazySingleton<SyncStatusWatcher>(() => SyncStatusWatcher(sl()));

  registerTodayFeature(sl);
  registerWeekFeature(sl);
  registerWeeklyLogFeature(sl);
  registerRoadmapFeature(sl);
  registerMoneyFeature(sl);
  registerWorkHoursFeature(sl);
  registerStatsFeature(sl);
  registerQuranFeature(sl); // after stats: reads its cached days
  registerSettingsFeature(sl);
  registerNotificationsFeature(sl);
  registerExportFeature(sl);
  registerOnboardingFeature(sl);
  registerHomeWidgetFeature(sl);
  // After today + notifications: replaces Today's +1 focus quick log.
  registerFocusFeature(sl);
  registerAccountFeature(sl);
  registerBackupFeature(sl);
  registerAppLockFeature(sl);
  registerRamadanFeature(sl);
  // WS-T: custom habits (B12), gentle milestones (D2), comeback week (D3).
  registerHabitsFeature(sl);
  // WS5: prayer method / place settings + the "مسافر؟" prompt.
  registerPrayerFeature(sl);
  registerMilestonesFeature(sl);
  registerComebackFeature(sl);
  // WS-X: monthly review (I4), insights (I5), year heatmap (M3).
  registerMonthlyReviewFeature(sl);
  registerInsightsFeature(sl);
  registerYearHeatmapFeature(sl);
  // WS4 (wave C): after today: one-line entry in (+), and the nightly
  // catch-up (replaces Today's `shutdown` handler for the 21:30 nudge).
  registerQuickEntryFeature(sl);
  registerCatchUpFeature(sl);
  registerWakeDetectFeature(sl);
  // Claude's notes (plan for tomorrow, insights, answers): docs/ai/.
  registerAiFeature(sl);
}
