import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/export/data/csv_export_service.dart';
import 'package:yawmi/features/export/domain/export_service.dart';

class _Client extends Mock implements SupabaseClient {}

class _Auth extends Mock implements AuthRepository {}

Map<String, dynamic> _expense(int n) => {
  'id': 'e$n',
  'user_id': 'u',
  'date': '2026-12-06',
  'created_at': '2026-12-06T10:00:00Z',
  'amount': n,
  'currency': 'EGP',
  'category': 'food',
};

void main() {
  late _Auth auth;

  setUp(() {
    auth = _Auth();
    when(() => auth.userId).thenReturn('u');
  });

  CsvExportService service(ExportPageFetcher fetch) =>
      CsvExportService(_Client(), auth, fetchPage: fetch);

  test('server down: throws ExportOfflineException instead of a partial file', () async {
    final s = service((_, _, _, _) => throw const SocketException('offline'));
    await expectLater(s.collect(), throwsA(isA<ExportOfflineException>()));
  });

  test('a failure on a later page is not a silent partial export either', () async {
    final s = service((table, _, from, _) async {
      if (table == 'expenses' && from > 0) throw const SocketException('dropped');
      if (table == 'expenses') {
        return [for (var i = 0; i < CsvExportService.pageSize; i++) _expense(i)];
      }
      return const [];
    });
    await expectLater(s.collect(), throwsA(isA<ExportOfflineException>()));
  });

  test('no session: offline too (never an empty "successful" export)', () async {
    when(() => auth.userId).thenReturn(null);
    final s = service((_, _, _, _) async => const []);
    await expectLater(s.collect(), throwsA(isA<ExportOfflineException>()));
  });

  test('custom habit tables not on the server yet: exported as empty', () async {
    final s = service((table, _, _, _) async {
      if (table.startsWith('habit')) {
        throw const PostgrestException(message: 'not found', code: 'PGRST205');
      }
      return const [];
    });
    final data = await s.collect();
    expect(data.habits, isEmpty);
    expect(data.habitChecks, isEmpty);
  });

  test('online: pages until a short page and returns every row', () async {
    final calls = <String>[];
    final s = service((table, uid, from, to) async {
      calls.add('$table:$from-$to');
      expect(uid, 'u');
      if (table != 'expenses') return const [];
      final size = from == 0 ? CsvExportService.pageSize : 3;
      return [for (var i = 0; i < size; i++) _expense(from + i)];
    });
    final data = await s.collect();
    expect(data.expenses, hasLength(CsvExportService.pageSize + 3));
    expect(data.days, isEmpty);
    expect(calls, [
      'days:0-999',
      'expenses:0-999',
      'expenses:1000-1999',
      'income:0-999',
      'habits:0-999',
      'habit_checks:0-999',
    ]);
  });
}
