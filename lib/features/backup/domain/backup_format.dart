import 'dart:convert';

/// One server table in the backup: how to page it and how to upsert it
/// back without duplicates.
class BackupTable {
  const BackupTable(
    this.name, {
    required this.onConflict,
    required this.orderBy,
    this.optional = false,
  });

  final String name;

  /// Primary key columns: upserting on them makes a restore idempotent
  /// (restoring the same file twice changes nothing the second time).
  final String onConflict;

  /// A stable order, so paging (PostgREST caps at 1000 rows) can't skip or
  /// repeat rows.
  final String orderBy;

  /// The table's migration may not be applied yet: a "table not found"
  /// answer means "no rows" (export) / "skip it" (restore), not a failure.
  final bool optional;
}

/// A parsed, validated backup file.
class BackupFile {
  const BackupFile({required this.exportedAt, required this.tables});

  final DateTime exportedAt;
  final Map<String, List<Map<String, dynamic>>> tables;

  int get rowCount => tables.values.fold(0, (n, rows) => n + rows.length);
}

/// The file isn't a Daab backup (or is from a newer, unknown version).
class BackupFormatException implements Exception {
  const BackupFormatException(this.reason);

  final String reason;

  @override
  String toString() => 'BackupFormatException($reason)';
}

/// The JSON backup (feature N1): one file with every row the user owns on
/// the server, in the server's own column names, so it is also readable
/// by a human or a script without the app.
///
/// ```json
/// {"app": "daab", "version": 1, "exported_at": "...Z",
///  "tables": {"days": [{...}], "expenses": [...], ...}}
/// ```
abstract final class BackupFormat {
  static const app = 'daab';
  static const version = 1;

  /// Every user-owned table, in restore order (profile first).
  /// `areas` / `roadmap_items` are shared seed data, not the user's.
  static const tables = <BackupTable>[
    BackupTable('profiles', onConflict: 'user_id', orderBy: 'user_id'),
    BackupTable('days', onConflict: 'user_id,date', orderBy: 'date'),
    BackupTable('expenses', onConflict: 'id', orderBy: 'id'),
    BackupTable('income', onConflict: 'id', orderBy: 'id'),
    BackupTable('tasks', onConflict: 'id', orderBy: 'id'),
    BackupTable(
      'weekly_reviews',
      onConflict: 'user_id,week_start',
      orderBy: 'week_start',
    ),
    BackupTable(
      'item_progress',
      onConflict: 'user_id,item_id',
      orderBy: 'item_id',
    ),
    BackupTable('receivables', onConflict: 'id', orderBy: 'id'),
    BackupTable('recurring_expenses', onConflict: 'id', orderBy: 'id'),
    BackupTable('quran_progress', onConflict: 'user_id', orderBy: 'user_id'),
    BackupTable(
      'hifz_weeks',
      onConflict: 'user_id,week_start',
      orderBy: 'week_start',
    ),
    // Friday check-in extras (migration 20261208000400).
    BackupTable(
      'area_counters',
      onConflict: 'user_id,week_start,area_id',
      // Not unique, but 7 areas x 52 weeks stays far below one page.
      orderBy: 'week_start',
    ),
    BackupTable('wins', onConflict: 'id', orderBy: 'id'),
    BackupTable(
      'body_checkins',
      onConflict: 'user_id,month',
      orderBy: 'month',
    ),
    // Custom habits (migration 20261208000300): habits before their checks
    // (foreign key).
    BackupTable('habits', onConflict: 'id', orderBy: 'id', optional: true),
    BackupTable(
      'habit_checks',
      onConflict: 'user_id,habit_id,date',
      orderBy: 'date',
      optional: true,
    ),
    // Weekly focus, H6 (migration 20261209000200).
    BackupTable(
      'week_plans',
      onConflict: 'user_id,week_start',
      orderBy: 'week_start',
      optional: true,
    ),
    // Monthly review (migration 20261209000300).
    BackupTable(
      'monthly_reviews',
      onConflict: 'user_id,month',
      orderBy: 'month',
      optional: true,
    ),
  ];

  /// Set by DB triggers; sending them back would be ignored at best.
  static const _serverOnly = {'updated_at'};

  static String encode(
    Map<String, List<Map<String, dynamic>>> rows,
    DateTime now,
  ) => const JsonEncoder.withIndent(' ').convert({
    'app': app,
    'version': version,
    'exported_at': now.toUtc().toIso8601String(),
    'tables': rows,
  });

  /// Parses and validates [raw]. Unknown tables are ignored (a newer app
  /// may add some); a wrong app / newer version is refused.
  static BackupFile decode(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      throw const BackupFormatException('not json');
    }
    if (json is! Map<String, dynamic> || json['app'] != app) {
      throw const BackupFormatException('not a daab backup');
    }
    final v = json['version'];
    if (v is! int || v > version) {
      throw const BackupFormatException('unknown version');
    }
    final tables = json['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const BackupFormatException('no tables');
    }
    final out = <String, List<Map<String, dynamic>>>{};
    for (final t in BackupFormat.tables) {
      final rows = tables[t.name];
      if (rows == null) continue;
      if (rows is! List || rows.any((r) => r is! Map<String, dynamic>)) {
        throw BackupFormatException('bad rows in ${t.name}');
      }
      out[t.name] = rows.cast<Map<String, dynamic>>();
    }
    return BackupFile(
      exportedAt:
          DateTime.tryParse(json['exported_at']?.toString() ?? '') ??
          DateTime(1970),
      tables: out,
    );
  }

  /// [rows] ready to upsert for user [uid]: owned by the CURRENT user (RLS
  /// would refuse anyone else's id, and restoring into a new account of the
  /// same person is the point), minus server-only columns.
  static List<Map<String, dynamic>> forUser(
    List<Map<String, dynamic>> rows,
    String uid,
  ) => [
    for (final r in rows)
      {
        for (final e in r.entries)
          if (!_serverOnly.contains(e.key)) e.key: e.value,
        'user_id': uid,
      },
  ];
}
