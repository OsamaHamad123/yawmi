import 'package:get_it/get_it.dart';

import '../stats/personal_targets_di.dart';
import 'presentation/year_heatmap_cubit.dart';

/// M3 year heatmap. Reads the stats (`days`) cache and the profile.
void registerYearHeatmapFeature(GetIt sl) {
  sl.registerFactory<YearHeatmapCubit>(
    () => YearHeatmapCubit(sl(), sl(), targets: () => readPersonalTargets(sl)),
  );
}
