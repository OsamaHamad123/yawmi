import 'package:get_it/get_it.dart';

import '../today/presentation/today_cubit.dart';
import 'data/home_widget_sync.dart';

/// Registers the home-screen widget sync. Started from main (`_warmUp`).
void registerHomeWidgetFeature(GetIt sl) {
  sl.registerLazySingleton<HomeWidgetSync>(
    () => HomeWidgetSync(
      // Listens to the shared Today cubit instead of hooking every log call:
      // every change Today shows is a change the widget should show.
      todayStates: sl<TodayCubit>().stream,
      todayState: () => sl<TodayCubit>().state,
      days: sl(),
      profile: sl(),
      prayers: sl(),
      auth: sl(),
    ),
    dispose: (s) => s.dispose(),
  );
}
