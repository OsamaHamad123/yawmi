import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/csv_builder.dart';
import '../domain/export_service.dart';

/// Builds 3 CSV files (days, expenses, income) and opens the share sheet,
/// so Osama can save them to Drive or open them in Excel.
class CsvExportService implements ExportService {
  CsvExportService(this._client, this._store, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final AuthRepository _auth;

  /// PostgREST caps a response at 1000 rows by default, so we page.
  static const _pageSize = 1000;

  @override
  Future<void> exportAll() async {
    final days = await _all('days', DayLog.fromJson);
    final expenses = await _all('expenses', Expense.fromJson);
    final income = await _all('income', Income.fromJson);

    final dir = await getTemporaryDirectory();
    final stamp = Dates.key(Dates.today());
    final files = <XFile>[
      await _write(dir, 'yawmi_days_$stamp.csv', CsvBuilder.days(days)),
      await _write(dir, 'yawmi_expenses_$stamp.csv', CsvBuilder.expenses(expenses)),
      await _write(dir, 'yawmi_income_$stamp.csv', CsvBuilder.income(income)),
    ];

    await SharePlus.instance.share(ShareParams(
      files: files,
      subject: MoneyStrings.exportSubject,
      text: MoneyStrings.exportText,
    ));
  }

  /// Every row of [table] from Supabase; if the network fails, the local
  /// cache (which may be partial, but is better than nothing).
  Future<List<T>> _all<T>(String table, T Function(Map<String, dynamic>) fromJson) async {
    final uid = _auth.userId;
    // No session: `user_id = ''` would "succeed" with zero rows.
    if (uid == null) return _store.values(table).map(fromJson).toList();
    try {
      final rows = <Map<String, dynamic>>[];
      for (var from = 0;; from += _pageSize) {
        final page = await _client
            .from(table)
            .select()
            .eq('user_id', uid)
            .order('date')
            .range(from, from + _pageSize - 1);
        rows.addAll(page);
        if (page.length < _pageSize) break;
      }
      return rows.map(fromJson).toList();
    } catch (_) {
      return _store.values(table).map(fromJson).toList();
    }
  }

  /// Written as raw UTF-8 bytes so nothing rewrites the CRLF line endings.
  Future<XFile> _write(Directory dir, String name, String csv) async {
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(utf8.encode(csv), flush: true);
    return XFile(file.path, mimeType: 'text/csv', name: name);
  }
}
