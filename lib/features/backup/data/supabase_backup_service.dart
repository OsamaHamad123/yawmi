import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/sync/sync_error.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/backup_format.dart';
import '../domain/backup_service.dart';

/// Rows [from]..[to] (inclusive) of [table] owned by [uid], ordered by
/// [orderBy]. Same paging idea as the CSV export's fetcher.
typedef BackupPageFetcher = Future<List<Map<String, dynamic>>> Function(
  String table,
  String uid,
  String orderBy,
  int from,
  int to,
);

typedef BackupUpserter = Future<void> Function(
  String table,
  List<Map<String, dynamic>> rows,
  String onConflict,
);

/// Shares the written file; returns when the sheet is dismissed.
typedef BackupSharer = Future<void> Function(File file);

/// Bytes of the file the user picked, or null when cancelled.
typedef BackupPicker = Future<Uint8List?> Function();

class SupabaseBackupService implements BackupService {
  SupabaseBackupService(
    SupabaseClient client,
    this._auth, {
    BackupPageFetcher? fetchPage,
    BackupUpserter? upsert,
    BackupSharer? share,
    BackupPicker? pick,
    DateTime Function()? now,
    Future<Directory> Function()? tempDir,
  }) : _fetchPage =
           fetchPage ??
           ((table, uid, orderBy, from, to) =>
               client.from(table).select().eq('user_id', uid).order(orderBy).range(from, to)),
       _upsert =
           upsert ??
           ((table, rows, onConflict) => client.from(table).upsert(rows, onConflict: onConflict)),
       _share = share ?? _shareFile,
       _pick = pick ?? _pickFile,
       _now = now ?? DateTime.now,
       _tempDir = tempDir ?? getTemporaryDirectory;

  final AuthRepository _auth;
  final BackupPageFetcher _fetchPage;
  final BackupUpserter _upsert;
  final BackupSharer _share;
  final BackupPicker _pick;
  final DateTime Function() _now;
  final Future<Directory> Function() _tempDir;

  static const pageSize = 1000;

  /// Rows per upsert request (keeps each request well under body limits).
  static const chunkSize = 500;

  @override
  Future<void> exportBackup() async {
    final uid = _uid();
    final rows = <String, List<Map<String, dynamic>>>{};
    try {
      for (final t in BackupFormat.tables) {
        rows[t.name] = await _all(t, uid);
      }
    } catch (e) {
      // Same rule as the CSV export: a partial backup that looks complete
      // is worse than "try again when online".
      throw BackupOfflineException(e);
    }
    final dir = await _tempDir();
    final file = File(
      '${dir.path}${Platform.pathSeparator}daab_backup_${Dates.key(Dates.today())}.json',
    );
    await file.writeAsBytes(utf8.encode(BackupFormat.encode(rows, _now())), flush: true);
    await _share(file);
  }

  Future<List<Map<String, dynamic>>> _all(BackupTable t, String uid) async {
    try {
      return await _pages(t, uid);
    } catch (e) {
      if (t.optional && isMissingColumnError(e)) return const [];
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _pages(BackupTable t, String uid) async {
    final rows = <Map<String, dynamic>>[];
    for (var from = 0; ; from += pageSize) {
      final List<Map<String, dynamic>> page;
      try {
        page = await _fetchPage(t.name, uid, t.orderBy, from, from + pageSize - 1);
      } on PostgrestException catch (e) {
        // A table whose migration is not applied yet holds no rows on the
        // server (its writes are parked on the device): back up nothing
        // for it instead of failing the whole backup.
        if (isMissingColumnError(e)) return rows;
        rethrow;
      }
      rows.addAll(page);
      if (page.length < pageSize) return rows;
    }
  }

  @override
  Future<int?> importBackup() async {
    final uid = _uid();
    final bytes = await _pick();
    if (bytes == null) return null;
    final String raw;
    try {
      raw = utf8.decode(bytes);
    } on FormatException {
      throw const BackupFormatException('not utf-8');
    }
    final backup = BackupFormat.decode(raw);
    var count = 0;
    try {
      for (final t in BackupFormat.tables) {
        final rows = BackupFormat.forUser(backup.tables[t.name] ?? const [], uid);
        for (var i = 0; i < rows.length; i += chunkSize) {
          final chunk = rows.sublist(i, (i + chunkSize).clamp(0, rows.length));
          try {
            await _upsert(t.name, chunk, t.onConflict);
          } catch (e) {
            // Table not on this server yet: restore the rest, skip it.
            if (t.optional && isMissingColumnError(e)) break;
            rethrow;
          }
          count += chunk.length;
        }
      }
    } catch (e) {
      // Upserts are idempotent: restoring the same file again after a
      // failure half-way simply finishes the job.
      throw BackupOfflineException(e);
    }
    return count;
  }

  String _uid() {
    final uid = _auth.userId;
    if (uid == null) throw const BackupOfflineException('no session');
    return uid;
  }

  static Future<void> _shareFile(File file) async {
    final name = file.uri.pathSegments.last;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json', name: name)],
        subject: SettingsStrings.backupSubject,
      ),
    );
  }

  static Future<Uint8List?> _pickFile() async {
    // FileType.any: Android's picker doesn't map ".json" reliably to a
    // MIME filter, and a wrong file is rejected by BackupFormat anyway.
    final file = await FilePicker.pickFile();
    return file?.readAsBytes();
  }
}
