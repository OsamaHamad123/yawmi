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

/// A server whose `days` table may not have `english_checks` yet
/// (migration 20261207000200 not applied).
class _SchemaRemote extends FakeRemote {
  bool migrated = false;

  @override
  Future<void> upsert(
    String table,
    Map<String, dynamic> row, {
    String? onConflict,
  }) async {
    if (!migrated && row.containsKey(DayLog.englishChecksColumn)) {
      throw const PostgrestException(
        message: "Could not find the 'english_checks' column of 'days' in the schema cache",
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
  const key = '2026-12-10';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_day_english_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _SchemaRemote();
    sync = SyncQueue.withRemote(
      store,
      remote,
      now: () => DateTime(2026, 12, 10, 14),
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
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle() async {
    await sync.flush();
    await sync.flush(force: true);
  }

  DayLog base() => DayLog.empty('u1', date).copyWith(quranPages: 1);

  test('after the migration: english_checks travels in its own op', () async {
    remote.migrated = true;
    await repo.saveDay(base());
    await repo.saveDay(base().copyWith(englishChecks: ['shadowing']));
    await settle();
    expect(remote.sentRows.last, {
      'user_id': 'u1',
      'date': key,
      'english_checks': ['shadowing'],
    });
  });

  test('before the migration: parked, other columns still sync', () async {
    await repo.saveDay(base());
    await repo.saveDay(
      base().copyWith(englishChecks: ['roleplay'], quranPages: 4),
    );
    await settle();
    expect(sync.parkedCount, 1);
    expect(sync.deadLetterCount, 0);
    expect(remote.sentRows.last, {
      'user_id': 'u1',
      'date': key,
      'quran_pages': 4,
    });
    expect(repo.cachedDay(date).englishChecks, ['roleplay']);
  });

  test(
    'a day cached before the column existed does not send an empty list',
    () async {
      remote.migrated = true;
      final old = base().toJson()..remove(DayLog.englishChecksColumn);
      await store.put('days', key, old);
      await repo.saveDay(DayLog.fromJson(old).copyWith(quranPages: 2));
      await settle();
      expect(remote.sentRows, [
        {'user_id': 'u1', 'date': key, 'quran_pages': 2},
      ]);
    },
  );

  test('a server row without the column keeps the local checks', () {
    final cached = base().copyWith(englishChecks: ['writing']).toJson();
    final server = base().toJson()
      ..remove(DayLog.englishChecksColumn)
      ..['quran_pages'] = 5;
    final merged = DayLog.fromServer(server, cached: cached);
    expect(merged.englishChecks, ['writing']);
    expect(merged.quranPages, 5);
    // Once the server has the column, its value wins.
    final migrated = DayLog.fromServer({
      ...server,
      'english_checks': <String>[],
    }, cached: cached);
    expect(migrated.englishChecks, isEmpty);
  });
}
