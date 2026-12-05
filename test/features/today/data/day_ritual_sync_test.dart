import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/today/data/supabase_day_repository.dart';

import '../../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

/// A server whose `days` table may not have the ritual columns yet
/// (migration 20261207000100).
class _SchemaRemote extends FakeRemote {
  bool migrated = false;

  static const _ritual = {'main_task', 'main_task_done', 'energy'};

  @override
  Future<void> upsert(
    String table,
    Map<String, dynamic> row, {
    String? onConflict,
  }) async {
    final unknown = row.keys.where(_ritual.contains).firstOrNull;
    if (!migrated && unknown != null) {
      calls.add('upsert:$table:${row['date']}:$unknown');
      throw PostgrestException(
        message:
            "Could not find the '$unknown' column of 'days' in the schema cache",
        code: 'PGRST204',
      );
    }
    await super.upsert(table, row, onConflict: onConflict);
  }
}

void main() {
  late Directory dir;
  late LocalStore store;
  late _SchemaRemote remote;
  late SyncQueue sync;
  late SupabaseDayRepository repo;
  final auth = _MockAuth();
  final date = DateTime(2026, 12, 10);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_day_ritual_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _SchemaRemote();
    sync = SyncQueue.withRemote(
      store,
      remote,
      now: () => DateTime(2026, 12, 10, 21),
    );
    when(() => auth.userId).thenReturn('u1');
    repo = SupabaseDayRepository(
      SupabaseClient('http://localhost', 'test'),
      store,
      sync,
      auth,
    );
  });

  tearDown(() async {
    sync.dispose();
    await sync.flush();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle() async {
    await sync.flush();
    await sync.flush(force: true);
  }

  DayLog base() => DayLog.empty('u1', date).copyWith(fajr: true);

  group('after the migration', () {
    setUp(() => remote.migrated = true);

    test('each ritual column travels in its own op', () async {
      await repo.saveDay(base());
      await settle();
      remote.sentRows.clear();
      await repo.saveDay(base().copyWith(mainTask: 'API', energy: 4));
      await settle();
      expect(remote.sentRows, [
        {'user_id': 'u1', 'date': '2026-12-10', 'main_task': 'API'},
        {'user_id': 'u1', 'date': '2026-12-10', 'energy': 4},
      ]);
    });

    test(
      "a new row with only tomorrow's task: row first, then the task",
      () async {
        await repo.saveDay(DayLog.empty('u1', date).copyWith(mainTask: 'API'));
        await settle();
        expect(remote.sentRows, hasLength(2));
        expect(remote.sentRows.first.keys, isNot(contains('main_task')));
        expect(remote.sentRows.first.keys, isNot(contains('main_task_done')));
        expect(remote.sentRows.last, {
          'user_id': 'u1',
          'date': '2026-12-10',
          'main_task': 'API',
        });
      },
    );

    test(
      'a row cached before the columns existed does not send defaults',
      () async {
        // Old cache: no main_task / main_task_done / energy keys at all.
        final old = base().toJson()
          ..remove('main_task')
          ..remove('main_task_done')
          ..remove('energy');
        await store.put('days', '2026-12-10', old);
        await repo.saveDay(DayLog.fromJson(old).copyWith(quranPages: 2));
        await settle();
        expect(remote.sentRows, [
          {'user_id': 'u1', 'date': '2026-12-10', 'quran_pages': 2},
        ]);
      },
    );
  });

  group('before the migration (unknown column)', () {
    test('ritual ops are parked; other columns still sync', () async {
      await repo.saveDay(base());
      await repo.saveDay(base().copyWith(mainTask: 'API', mainTaskDone: true));
      await repo.saveDay(
        base().copyWith(mainTask: 'API', mainTaskDone: true, quranPages: 3),
      );
      await settle();
      expect(sync.deadLetterCount, 0);
      expect(sync.parkedCount, 2);
      expect(remote.sentRows.last, {
        'user_id': 'u1',
        'date': '2026-12-10',
        'quran_pages': 3,
      });
      expect(
        sync.isParked(
          'days',
          'date',
          '2026-12-10',
          requiresColumn: 'main_task',
        ),
        isTrue,
      );
      expect(
        sync.isParked('days', 'date', '2026-12-10', requiresColumn: 'energy'),
        isFalse,
      );
      // The local value survives.
      expect(repo.cachedDay(date).mainTask, 'API');
    });
  });

  group('fromServer', () {
    test('keeps cached ritual values when the server row has no such keys', () {
      final cached = base().copyWith(mainTask: 'API', energy: 3).toJson();
      final server = base().toJson()
        ..remove('main_task')
        ..remove('main_task_done')
        ..remove('energy');
      final merged = DayLog.fromServer(server, cached: cached);
      expect(merged.mainTask, 'API');
      expect(merged.energy, 3);
    });

    test('takes the server value once the column exists, unless parked', () {
      final cached = base().copyWith(mainTask: 'local').toJson();
      final server = base().copyWith(mainTask: 'server').toJson();
      expect(DayLog.fromServer(server, cached: cached).mainTask, 'server');
      expect(
        DayLog.fromServer(
          server,
          cached: cached,
          keepLocal: {DayLog.mainTaskColumn},
        ).mainTask,
        'local',
      );
    });
  });
}
