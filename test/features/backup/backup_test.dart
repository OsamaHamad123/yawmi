import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/backup/data/supabase_backup_service.dart';
import 'package:yawmi/features/backup/domain/backup_format.dart';
import 'package:yawmi/features/backup/domain/backup_service.dart';
import 'package:yawmi/features/backup/presentation/backup_cubit.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockService extends Mock implements BackupService {}

/// A fake server: rows per table, with PostgREST-style paging and upserts
/// keyed on the table's conflict columns.
class _FakeServer {
  final rows = <String, List<Map<String, dynamic>>>{};

  Future<List<Map<String, dynamic>>> fetch(
    String table,
    String uid,
    String orderBy,
    int from,
    int to,
  ) async {
    final all = (rows[table] ?? []).where((r) => r['user_id'] == uid).toList()
      ..sort((a, b) => '${a[orderBy]}'.compareTo('${b[orderBy]}'));
    if (from >= all.length) return [];
    return all.sublist(from, (to + 1).clamp(0, all.length));
  }

  Future<void> upsert(
    String table,
    List<Map<String, dynamic>> batch,
    String onConflict,
  ) async {
    final cols = onConflict.split(',');
    final list = rows.putIfAbsent(table, () => []);
    for (final r in batch) {
      list
        ..removeWhere((o) => cols.every((c) => o[c] == r[c]))
        ..add(r);
    }
  }
}

void main() {
  group('BackupFormat', () {
    test('round-trips and ignores unknown tables', () {
      final raw = BackupFormat.encode({
        'days': [
          {'user_id': 'u1', 'date': '2026-12-05', 'fajr': true},
        ],
      }, DateTime.utc(2026, 12, 5, 10));
      final withExtra = (jsonDecode(raw) as Map<String, dynamic>)
        ..['tables'] = {
          ...(jsonDecode(raw) as Map<String, dynamic>)['tables']
              as Map<String, dynamic>,
          'from_the_future': [<String, dynamic>{}],
        };
      final file = BackupFormat.decode(jsonEncode(withExtra));
      expect(file.tables.keys, ['days']);
      expect(file.rowCount, 1);
      expect(file.exportedAt, DateTime.utc(2026, 12, 5, 10));
    });

    test('refuses other files and newer versions', () {
      expect(
        () => BackupFormat.decode('nope'),
        throwsA(isA<BackupFormatException>()),
      );
      expect(
        () => BackupFormat.decode('{"app":"other","version":1,"tables":{}}'),
        throwsA(isA<BackupFormatException>()),
      );
      expect(
        () => BackupFormat.decode('{"app":"daab","version":99,"tables":{}}'),
        throwsA(isA<BackupFormatException>()),
      );
      expect(
        () => BackupFormat.decode(
          '{"app":"daab","version":1,"tables":{"days":[1]}}',
        ),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('forUser re-owns rows and drops server-only columns', () {
      final out = BackupFormat.forUser([
        {'id': 'e1', 'user_id': 'old', 'updated_at': 'x', 'amount': 5},
      ], 'new');
      expect(out.single, {'id': 'e1', 'user_id': 'new', 'amount': 5});
    });
  });

  group('SupabaseBackupService', () {
    late _FakeServer server;
    late _MockAuth auth;
    File? shared;
    Uint8List? picked;
    late Directory tmp;

    setUpAll(
      () async => tmp = await Directory.systemTemp.createTemp('yawmi_backup'),
    );
    tearDownAll(() => tmp.deleteSync(recursive: true));

    SupabaseBackupService build() => SupabaseBackupService(
      SupabaseClient('http://localhost', 'test-key'),
      auth,
      fetchPage: server.fetch,
      upsert: server.upsert,
      share: (f) async => shared = f,
      pick: () async => picked,
      now: () => DateTime.utc(2026, 12, 5),
      tempDir: () async => tmp,
    );

    setUp(() {
      server = _FakeServer();
      auth = _MockAuth();
      when(() => auth.userId).thenReturn('u1');
      shared = null;
      picked = null;
    });

    test('exports every page of every table, then restores idempotently', () async {
      // More than one page of days, plus another user's row that must not leak.
      server.rows['days'] = [
        for (var i = 0; i < SupabaseBackupService.pageSize + 5; i++)
          {
            'user_id': 'u1',
            'date': 'd${i.toString().padLeft(5, '0')}',
            'quran_pages': i,
          },
        {'user_id': 'someone-else', 'date': 'x'},
      ];
      server.rows['expenses'] = [
        {'id': 'e1', 'user_id': 'u1', 'amount': 20, 'updated_at': 't'},
      ];

      await build().exportBackup();
      final file = BackupFormat.decode(await shared!.readAsString());
      expect(
        file.tables['days'],
        hasLength(SupabaseBackupService.pageSize + 5),
      );
      expect(file.tables['expenses']!.single['id'], 'e1');
      expect(file.tables['tasks'], isEmpty);

      // Restore into a fresh account (same person, new user id).
      when(() => auth.userId).thenReturn('u2');
      picked = await shared!.readAsBytes();
      final first = await build().importBackup();
      final second = await build().importBackup();
      expect(first, SupabaseBackupService.pageSize + 6);
      expect(second, first);
      final u2Days = server.rows['days']!.where((r) => r['user_id'] == 'u2');
      expect(
        u2Days,
        hasLength(SupabaseBackupService.pageSize + 5),
      ); // no duplicates
      final e1 = server.rows['expenses']!
          .where((r) => r['user_id'] == 'u2')
          .single;
      expect(e1.containsKey('updated_at'), isFalse);
    });

    test('custom habit tables missing on the server: backup still works', () async {
      const missing = PostgrestException(message: 'nf', code: 'PGRST205');
      server.rows['habits'] = [
        {'id': 'h1', 'user_id': 'u1', 'title': 'قراءة'},
      ];
      final service = SupabaseBackupService(
        SupabaseClient('http://localhost', 'test-key'),
        auth,
        fetchPage: (table, uid, orderBy, from, to) {
          if (table == 'habit_checks') throw missing;
          return server.fetch(table, uid, orderBy, from, to);
        },
        upsert: (table, rows, onConflict) {
          if (table.startsWith('habit')) throw missing;
          return server.upsert(table, rows, onConflict);
        },
        share: (f) async => shared = f,
        pick: () async => picked,
        tempDir: () async => tmp,
      );
      await service.exportBackup();
      final file = BackupFormat.decode(await shared!.readAsString());
      expect(file.tables['habits'], hasLength(1));
      expect(file.tables['habit_checks'], isEmpty);
      picked = await shared!.readAsBytes();
      // Restore skips the habits (no table) instead of failing everything.
      expect(await service.importBackup(), 0);
    });

    test('a failing page shares nothing', () async {
      final service = SupabaseBackupService(
        SupabaseClient('http://localhost', 'test-key'),
        auth,
        fetchPage: (table, uid, orderBy, from, to) =>
            throw const SocketException('offline'),
        share: (f) async => shared = f,
      );
      await expectLater(
        service.exportBackup(),
        throwsA(isA<BackupOfflineException>()),
      );
      expect(shared, isNull);
    });

    test('a table whose migration is not applied yet is backed up empty',
        () async {
      final service = SupabaseBackupService(
        SupabaseClient('http://localhost', 'test-key'),
        auth,
        fetchPage: (table, uid, orderBy, from, to) async {
          if (table == 'wins') {
            throw const PostgrestException(message: 'x', code: 'PGRST205');
          }
          return [];
        },
        share: (f) async => shared = f,
        tempDir: () async => tmp,
      );
      await service.exportBackup();
      final file = BackupFormat.decode(await shared!.readAsString());
      expect(file.tables['wins'], isEmpty);
      expect(file.tables.keys, containsAll(['area_counters', 'body_checkins']));
    });

    test(
      'cancelled picker returns null; a wrong file is refused before any write',
      () async {
        expect(await build().importBackup(), isNull);
        picked = Uint8List.fromList(utf8.encode('{"hello": 1}'));
        await expectLater(
          build().importBackup(),
          throwsA(isA<BackupFormatException>()),
        );
        expect(server.rows, isEmpty);
      },
    );
  });

  group('BackupCubit', () {
    late _MockService service;
    setUp(() => service = _MockService());

    blocTest<BackupCubit, BackupState>(
      'restore reports the count',
      setUp: () => when(service.importBackup).thenAnswer((_) async => 12),
      build: () => BackupCubit(service),
      act: (c) => c.import(),
      expect: () => [
        const BackupState(busy: BackupBusy.importing),
        const BackupState(message: BackupMessage.restored, restored: 12),
      ],
    );

    blocTest<BackupCubit, BackupState>(
      'cancelled restore says nothing',
      setUp: () => when(service.importBackup).thenAnswer((_) async => null),
      build: () => BackupCubit(service),
      act: (c) => c.import(),
      expect: () => [
        const BackupState(busy: BackupBusy.importing),
        const BackupState(),
      ],
    );

    blocTest<BackupCubit, BackupState>(
      'wrong file / offline / server refusal map to distinct messages',
      setUp: () {
        var call = 0;
        when(service.importBackup).thenAnswer((_) async {
          call++;
          if (call == 1) throw const BackupFormatException('x');
          if (call == 2) {
            throw const BackupOfflineException(SocketException('off'));
          }
          throw const BackupOfflineException(
            PostgrestException(message: 'fk', code: '23503'),
          );
        });
      },
      build: () => BackupCubit(service),
      act: (c) async {
        await c.import();
        await c.import();
        await c.import();
      },
      expect: () => [
        const BackupState(busy: BackupBusy.importing),
        const BackupState(message: BackupMessage.badFile),
        const BackupState(busy: BackupBusy.importing),
        const BackupState(message: BackupMessage.offline),
        const BackupState(busy: BackupBusy.importing),
        const BackupState(message: BackupMessage.restoreFailed),
      ],
    );

    blocTest<BackupCubit, BackupState>(
      'export offline',
      setUp: () =>
          when(service.exportBackup).thenThrow(const BackupOfflineException()),
      build: () => BackupCubit(service),
      act: (c) => c.export(),
      expect: () => [
        const BackupState(busy: BackupBusy.exporting),
        const BackupState(message: BackupMessage.offline),
      ],
    );
  });
}
