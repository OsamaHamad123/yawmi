/// Full JSON backup of the user's server rows (N1) and its restore.
abstract interface class BackupService {
  /// Reads every row from the server and opens the share sheet with one
  /// JSON file. Throws [BackupOfflineException] if the server can't be
  /// read completely (nothing is shared then).
  Future<void> exportBackup();

  /// Lets the user pick a backup file and upserts it. Returns the number
  /// of rows restored, or null if the user cancelled the picker. Throws
  /// `BackupFormatException` for a wrong file, [BackupOfflineException]
  /// when the server can't be reached.
  Future<int?> importBackup();
}

class BackupOfflineException implements Exception {
  const BackupOfflineException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'BackupOfflineException($cause)';
}
