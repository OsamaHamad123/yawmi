import 'package:get_it/get_it.dart';

import '../export/domain/export_service.dart';
import 'presentation/settings_cubit.dart';

/// Registers the settings feature's repositories and cubits.
void registerSettingsFeature(GetIt sl) {
  sl.registerFactory<SettingsCubit>(
    () => SettingsCubit(
      sl(),
      sl(),
      sl(),
      sl(),
      // Export is built by another feature; the button degrades gracefully
      // (SnackBar) if it isn't registered yet.
      exporter: sl.isRegistered<ExportService>() ? sl<ExportService>() : null,
    ),
  );
}
