/// Exports days / expenses / income as CSV via the share sheet
/// (owned by the export feature, called from Settings).
abstract interface class ExportService {
  Future<void> exportAll();
}
