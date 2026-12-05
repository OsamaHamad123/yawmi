import 'package:get_it/get_it.dart';

import '../../core/design_system/design_system.dart';
import '../../core/storage/local_store.dart';
import '../export/domain/export_service.dart';
import '../money/data/budget_limits_store.dart';
import 'presentation/settings_cubit.dart';
import 'presentation/sync_cubit.dart';

/// Registers the settings feature's cubits and applies the saved device
/// settings that must be live before the first frame (haptics).
void registerSettingsFeature(GetIt sl) {
  // The store's boxes are already open (main awaits init before DI).
  if (sl.isRegistered<LocalStore>()) {
    DsHaptics.enabled = SettingsCubit.readHaptics(sl<LocalStore>());
  }
  sl
    ..registerFactory<SettingsCubit>(
      () => SettingsCubit(
        sl(),
        sl(),
        sl(),
        sl(),
        // Export is built by another feature; the button degrades gracefully
        // (SnackBar) if it isn't registered yet.
        exporter: sl.isRegistered<ExportService>() ? sl<ExportService>() : null,
        limits: sl.isRegistered<BudgetLimitsStore>() ? sl<BudgetLimitsStore>() : null,
      ),
    )
    ..registerFactory<SyncSectionCubit>(() => SyncSectionCubit(sl()));
}
