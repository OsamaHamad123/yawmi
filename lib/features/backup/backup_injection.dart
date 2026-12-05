import 'package:get_it/get_it.dart';

import 'data/supabase_backup_service.dart';
import 'domain/backup_service.dart';
import 'presentation/backup_cubit.dart';

/// Registers the JSON backup / restore (Settings → الخصوصية والأمان).
void registerBackupFeature(GetIt sl) {
  sl
    ..registerLazySingleton<BackupService>(
      () => SupabaseBackupService(sl(), sl()),
    )
    ..registerFactory<BackupCubit>(() => BackupCubit(sl()));
}
