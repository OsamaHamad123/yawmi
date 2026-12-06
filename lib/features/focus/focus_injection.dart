import 'package:get_it/get_it.dart';

import '../../core/program/program_calendar.dart';
import '../../core/router/quick_log.dart';
import '../../core/utils/dates.dart';
import '../profile/domain/profile_repository.dart';
import '../today/domain/day_repository.dart';
import '../today/presentation/today_cubit.dart';
import 'data/local_focus_notifier.dart';
import 'data/local_focus_store.dart';
import 'domain/focus_notifier.dart';
import 'domain/focus_store.dart';
import 'presentation/focus_cubit.dart';
import 'presentation/focus_page.dart';

/// Registers the focus timer (E1 + E3). Call after the today and
/// notifications features (everything here is resolved lazily anyway).
void registerFocusFeature(GetIt sl) {
  sl
    ..registerLazySingleton<FocusStore>(() => LocalFocusStore(sl()))
    ..registerLazySingleton<FocusNotifier>(() => LocalFocusNotifier(sl()))
    // One per app session, never closed by a page: a running session keeps
    // ticking and is counted even when the timer page is not open.
    ..registerLazySingleton<FocusCubit>(
      () => FocusCubit(
        store: sl(),
        notifier: sl(),
        // Through the Today cubit (not the repository directly), so the
        // Today tile updates at once and the write takes the normal path:
        // cache + field-level sync patch + "day logged" notification hook.
        logSession: (date) async {
          final today = sl<TodayCubit>()..ensureLoaded();
          await today.addFocus(1, on: date);
          return today.dayOn(date).focusSessions;
        },
        sessionsOn: (date) => sl<DayRepository>().cachedDay(date).focusSessions,
        weekOf: (now) => ProgramCalendar(sl<ProfileRepository>().current().programStart).week(now),
        mainTaskOn: (now) {
          final day = sl<DayRepository>().cachedDay(Dates.logicalDate(now));
          return day.mainTaskDone ? null : day.mainTask;
        },
      ),
      dispose: (c) => c.close(),
    );

  // The (+) sheet's "تركيز" tile opens the timer instead of a blind +1
  // (the counter sheet on a long-press of the Today tile still corrects
  // the count by hand).
  if (sl.isRegistered<QuickLogRegistry>()) {
    sl<QuickLogRegistry>().register(QuickLogKind.focus, (context, _) => openFocusPage(context));
  }
}
