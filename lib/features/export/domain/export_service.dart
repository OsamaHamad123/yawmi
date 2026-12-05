/// Exports days / expenses / income as CSV via the share sheet
/// (owned by the export feature, called from Settings).
abstract interface class ExportService {
  /// Throws [ExportOfflineException] when the full history can't be read
  /// from the server: nothing is shared then (see the implementation).
  Future<void> exportAll();
}

/// The server could not be reached (or there is no session), so a complete
/// export is impossible right now. The UI offers a retry.
class ExportOfflineException implements Exception {
  const ExportOfflineException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'ExportOfflineException($cause)';
}
