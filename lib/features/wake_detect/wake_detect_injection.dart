import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import 'data/local_first_open_log.dart';
import 'domain/first_open_log.dart';

/// "Detect, then confirm" (wave C): the first open after Fajr feeds the
/// NowCard's "صحيت الساعة X؟". Today's cubit reads it lazily.
void registerWakeDetectFeature(GetIt sl) {
  sl.registerLazySingleton<FirstOpenLog>(
    () => LocalFirstOpenLog(
      sl(),
      // Null = cold start before the first lifecycle event: a launch.
      isForeground: () {
        final s = WidgetsBinding.instance.lifecycleState;
        return s == null || s == AppLifecycleState.resumed;
      },
    ),
  );
}
