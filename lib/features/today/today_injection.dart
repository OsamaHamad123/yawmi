import 'package:get_it/get_it.dart';

import '../../core/router/quick_log.dart';
import '../../core/time/day_clock.dart';
import '../ai/ai_injection.dart';
import '../notifications/data/notification_action_handler.dart';
import '../quran/domain/quran_position_tracker.dart';
import '../ramadan/domain/ramadan_prefs.dart';
import '../wake_detect/domain/first_open_log.dart';
import '../week/domain/open_week_titles.dart';
import 'data/local_main_task_slot.dart';
import 'data/local_shutdown_log.dart';
import 'data/supabase_day_repository.dart';
import 'data/supabase_expense_repository.dart';
import 'domain/day_repository.dart';
import 'domain/day_ritual.dart';
import 'domain/expense_repository.dart';
import 'domain/today_tile_prefs.dart';
import 'presentation/settings/today_tiles_settings_cubit.dart';
import 'presentation/today_cubit.dart';
import 'presentation/today_quick_logs.dart';
import 'today_targets_di.dart';

/// Registers the today feature's repositories, cubit and quick-log sheets.
void registerTodayFeature(GetIt sl) {
  // Shared: Week/notifications can listen to the same day changes later.
  if (!sl.isRegistered<DayClock>()) {
    sl.registerLazySingleton<DayClock>(DayClock.new, dispose: (c) => c.dispose());
  }
  sl
    ..registerLazySingleton<DayRepository>(() => SupabaseDayRepository(sl(), sl(), sl(), sl()))
    ..registerLazySingleton<ExpenseRepository>(
      () => SupabaseExpenseRepository(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<ShutdownLog>(() => LocalShutdownLog(sl()))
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
        dayClock: sl(),
        dayUpdates: sl.isRegistered<NotificationActionHandler>()
            ? sl<NotificationActionHandler>().dayUpdates
            : null,
        shutdown: sl(),
        // Resolved per call: the week feature registers after this one.
        // Claude's plan for that date first (docs/ai/nightly.md).
        mainTaskIdeas: (date) => {
          ?cachedClaudeMainTask(sl(), date),
          if (sl.isRegistered<OpenWeekTitles>()) ...sl<OpenWeekTitles>().openTitles(date),
        }.toList(),
        // F5: the khatma position follows the Quran stepper.
        onQuranPages: (delta) async {
          if (sl.isRegistered<QuranPositionTracker>()) {
            await sl<QuranPositionTracker>().onPagesRead(delta);
          }
        },
        // Device-only prefs, re-read on every derive (cheap Hive read).
        ramadanPrefs: () => RamadanPrefs.fromStore(sl()),
        // Per-tile visibility (device-only), re-read on every derive.
        tilePrefs: () => TodayTilePrefs.fromStore(sl()),
        // Personal targets (+ comeback halving), re-read on every derive.
        targets: (date) => readTodayTargets(sl, date),
        // Wave C "detect, then confirm": registered after this feature.
        // The ritual's "إمتى؟" (device-only, drives a reminder).
        onTomorrowSlot: (day, slot) => LocalMainTaskSlot(sl()).set(day, slot),
        firstOpenAfterFajr: (now, fajr) =>
            sl.isRegistered<FirstOpenLog>() ? sl<FirstOpenLog>().firstOpenAfter(now, fajr) : null,
      ),
      dispose: (c) => c.close(),
    )
    // Settings → "مربعات اليوم" (TodayTilesSettingsSection).
    ..registerFactory<TodayTilesSettingsCubit>(
      () => TodayTilesSettingsCubit(sl(), onChanged: () => sl<TodayCubit>().tick()),
    );

  if (sl.isRegistered<QuickLogRegistry>()) {
    registerTodayQuickLogs(sl<QuickLogRegistry>(), () => sl<TodayCubit>());
  }
}
