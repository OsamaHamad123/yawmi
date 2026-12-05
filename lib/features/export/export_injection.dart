import 'package:get_it/get_it.dart';

import 'data/csv_export_service.dart';
import 'domain/export_service.dart';

/// Registers the export feature's services.
void registerExportFeature(GetIt sl) {
  sl.registerLazySingleton<ExportService>(() => CsvExportService(sl(), sl(), sl()));
}
