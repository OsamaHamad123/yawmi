import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/sync/sync_error.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../../habits/domain/custom_habit.dart';
import '../domain/csv_builder.dart';
import '../domain/export_service.dart';

/// One page of [table] rows owned by [uid], ordered by date, rows
/// [from]..[to] inclusive (PostgREST `range`). Injectable for tests.
typedef ExportPageFetcher = Future<List<Map<String, dynamic>>> Function(
  String table,
  String uid,
  int from,
  int to,
);

/// Everything one export contains.
typedef ExportData = ({
  List<DayLog> days,
  List<Expense> expenses,
  List<Income> income,
  List<CustomHabit> habits,
  List<HabitCheck> habitChecks,
});

/// Builds 3 CSV files (days, expenses, income; plus habits when he has any) and opens the share sheet,
/// so Osama can save them to Drive or open them in Excel.
class CsvExportService implements ExportService {
  CsvExportService(SupabaseClient client, this._auth, {ExportPageFetcher? fetchPage})
    : _fetchPage =
          fetchPage ??
          ((table, uid, from, to) => client
              .from(table)
              .select()
              .eq('user_id', uid)
              // `habits` has no date column.
              .order(table == 'habits' ? 'created_at' : 'date')
              .range(from, to));

  final AuthRepository _auth;
  final ExportPageFetcher _fetchPage;

  /// PostgREST caps a response at 1000 rows by default, so we page.
  static const pageSize = 1000;

  @override
  Future<void> exportAll() async {
    final data = await collect();

    final dir = await getTemporaryDirectory();
    final stamp = Dates.key(Dates.today());
    final files = <XFile>[
      await _write(dir, 'yawmi_days_$stamp.csv', CsvBuilder.days(data.days)),
      await _write(dir, 'yawmi_expenses_$stamp.csv', CsvBuilder.expenses(data.expenses)),
      await _write(dir, 'yawmi_income_$stamp.csv', CsvBuilder.income(data.income)),
      if (data.habits.isNotEmpty)
        await _write(
          dir,
          'yawmi_habits_$stamp.csv',
          CsvBuilder.habits(data.habits, data.habitChecks),
        ),
    ];

    await SharePlus.instance.share(
      ShareParams(files: files, subject: MoneyStrings.exportSubject, text: MoneyStrings.exportText),
    );
  }

  /// The full history from the server, or [ExportOfflineException].
  @visibleForTesting
  Future<ExportData> collect() async => (
    days: await _all('days', DayLog.fromJson),
    expenses: await _all('expenses', Expense.fromJson),
    income: await _all('income', Income.fromJson),
    habits: await _optional('habits', CustomHabit.fromJson),
    habitChecks: await _optional('habit_checks', HabitCheck.fromJson),
  );

  /// Like [_all], for a table whose migration may not be applied yet
  /// (custom habits): "table not found" = no rows, not "offline".
  Future<List<T>> _optional<T>(String table, T Function(Map<String, dynamic>) fromJson) async {
    try {
      return await _all(table, fromJson);
    } on ExportOfflineException catch (e) {
      if (e.cause case final cause? when isMissingColumnError(cause)) return const [];
      rethrow;
    }
  }

  /// Every row of [table] from Supabase.
  ///
  /// No fallback to the local cache any more: it only holds what the screens
  /// pulled (Stats ~120 days, Money ~2 months) plus local writes, so a file
  /// built from it looked complete while missing older history. A backup you
  /// can't trust is worse than "try again when online".
  Future<List<T>> _all<T>(String table, T Function(Map<String, dynamic>) fromJson) async {
    final uid = _auth.userId;
    // No session: `user_id = ''` would "succeed" with zero rows.
    if (uid == null) throw const ExportOfflineException('no session');
    final rows = <Map<String, dynamic>>[];
    try {
      for (var from = 0; ; from += pageSize) {
        final page = await _fetchPage(table, uid, from, from + pageSize - 1);
        rows.addAll(page);
        if (page.length < pageSize) break;
      }
    } catch (e) {
      throw ExportOfflineException(e);
    }
    return rows.map(fromJson).toList();
  }

  /// Written as raw UTF-8 bytes so nothing rewrites the CRLF line endings.
  Future<XFile> _write(Directory dir, String name, String csv) async {
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(utf8.encode(csv), flush: true);
    return XFile(file.path, mimeType: 'text/csv', name: name);
  }
}
