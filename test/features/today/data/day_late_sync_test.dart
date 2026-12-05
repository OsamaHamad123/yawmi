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

/// A server whose `days` table may not have `late_prayers` yet.
class _SchemaRemote extends FakeRemote {
  bool migrated = false;

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) async {
    if (!migrated && row.containsKey('late_prayers')) {
      calls.add('upsert:$table:${row['date']}:late');
      throw const PostgrestException(
        message: "Could not find the 'late_prayers' column of 'days' in the schema cache",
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
  late DateTime now;
  final auth = _MockAuth();
  final date = DateTime(2026, 12, 10);

  SupabaseDayRepository newRepo() =>
      SupabaseDayRepository(SupabaseClient('http://localhost', 'test'), store, sync, auth);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_day_late_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _SchemaRemote();
    now = DateTime(2026, 12, 10, 14);
    sync = SyncQueue.withRemote(store, remote, now: () => now);
    when(() => auth.userId).thenReturn('u1');
    repo = newRepo();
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

    test('marking late sends late_prayers in its own op', () async {
      await repo.saveDay(base());
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      expect(remote.sentRows.last, {
        'user_id': 'u1',
        'date': '2026-12-10',
        'late_prayers': ['fajr'],
      });
      expect(repo.cachedDay(date).latePrayers, ['fajr']);
    });

    test('a new day with a late prayer: row first, then the late op', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      expect(remote.sentRows, hasLength(2));
      expect(remote.sentRows.first.containsKey('late_prayers'), isFalse);
      expect(remote.sentRows.first['fajr'], isTrue);
      expect(remote.sentRows.last['late_prayers'], ['fajr']);
    });

    test('unlogging sends the prayer, then the cleared late list', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      remote.sentRows.clear();
      await repo.saveDay(base().copyWith(fajr: false, latePrayers: []));
      await settle();
      expect(remote.sentRows, [
        {'user_id': 'u1', 'date': '2026-12-10', 'fajr': false},
        {'user_id': 'u1', 'date': '2026-12-10', 'late_prayers': <String>[]},
      ]);
    });

    test('an unchanged late list (fresh JSON list) is not re-sent', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      final n = remote.sentRows.length;
      await repo.saveDay(repo.cachedDay(date).copyWith(quranPages: 2));
      await settle();
      expect(remote.sentRows.length, n + 1);
      expect(remote.sentRows.last, {'user_id': 'u1', 'date': '2026-12-10', 'quran_pages': 2});
    });
  });

  group('before the migration (unknown column)', () {
    test('late is parked, not dead-lettered; other columns still sync', () async {
      await repo.saveDay(base());
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await repo.saveDay(base().copyWith(latePrayers: ['fajr'], quranPages: 3));
      await settle();
      expect(sync.deadLetterCount, 0);
      expect(sync.pendingCount, 0);
      expect(sync.parkedCount, 1);
      expect(remote.sentRows.last, {'user_id': 'u1', 'date': '2026-12-10', 'quran_pages': 3});
      expect(repo.cachedDay(date).latePrayers, ['fajr']);
      expect(sync.isParked('days', 'date', '2026-12-10'), isTrue);
    });

    test('while known missing, more late ops park without a request', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      final lateCalls = remote.calls.where((c) => c.endsWith(':late')).length;
      await repo.saveDay(base().copyWith(dhuhr: true, latePrayers: ['fajr', 'dhuhr']));
      await settle();
      expect(remote.calls.where((c) => c.endsWith(':late')).length, lateCalls);
      expect(sync.parkedCount, 1); // newest value replaced the older one
      expect(sync.deadLetterCount, 0);
    });

    test('once migrated, the parked value is replayed (on recheck)', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      expect(sync.parkedCount, 1);
      remote.migrated = true;
      now = now.add(SyncQueue.parkRecheck);
      await settle();
      expect(sync.parkedCount, 0);
      expect(remote.sentRows.last['late_prayers'], ['fajr']);
    });

    test('a fresh queue (app restart) retries parked ops on its first flush', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['isha']));
      await settle();
      sync.dispose();
      remote.migrated = true;
      sync = SyncQueue.withRemote(store, remote, now: () => now);
      await settle();
      expect(sync.parkedCount, 0);
      expect(remote.sentRows.last['late_prayers'], ['isha']);
    });

    test('a newer late value replaces the parked one, never the reverse', () async {
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      remote.migrated = true;
      // Sent right away (not known missing to a new process); then the
      // parked older value must not replay over it.
      sync.dispose();
      sync = SyncQueue.withRemote(store, remote, now: () => now);
      repo = newRepo();
      await repo.saveDay(repo.cachedDay(date).copyWith(latePrayers: []));
      await settle();
      expect(sync.parkedCount, 0);
      final lateRows = remote.sentRows.where((r) => r.containsKey('late_prayers')).toList();
      expect(lateRows.single['late_prayers'], isEmpty);
    });
  });

  group('server rows without the column', () {
    test('fromServer keeps cached late marks when the key is missing', () {
      final cached = base().copyWith(latePrayers: ['fajr']).toJson();
      final server = {...base().copyWith(quranPages: 4).toJson()}..remove('late_prayers');
      final merged = DayLog.fromServer(server, cached: cached);
      expect(merged.quranPages, 4);
      expect(merged.latePrayers, ['fajr']);
    });

    test('fromServer takes the server value once the column exists', () {
      final cached = base().copyWith(latePrayers: ['fajr']).toJson();
      final server = base().copyWith(latePrayers: ['isha']).toJson();
      expect(DayLog.fromServer(server, cached: cached).latePrayers, ['isha']);
      expect(
        DayLog.fromServer(server, cached: cached, keepLocal: {DayLog.lateColumn}).latePrayers,
        ['fajr'],
      );
    });
  });

  group('legacy device-only marks (today.late.<date>)', () {
    Future<void> legacy(String dateKey, List<String> late) =>
        store.put('settings', 'today.late.$dateKey', {'late': late});

    test('are folded into the cached row, synced, and the keys deleted', () async {
      remote.migrated = true;
      await repo.saveDay(base().copyWith(isha: true));
      await settle();
      await legacy('2026-12-10', ['isha', 'fajr']);
      expect(await repo.migrateLegacyLateMarks(), 1);
      await settle();
      expect(repo.cachedDay(date).latePrayers, ['fajr', 'isha']);
      expect(store.get('settings', 'today.late.2026-12-10'), isNull);
      expect(remote.sentRows.last, {
        'user_id': 'u1',
        'date': '2026-12-10',
        'late_prayers': ['fajr', 'isha'],
      });
    });

    test('is idempotent: a second run (or an already-folded key) sends nothing', () async {
      remote.migrated = true;
      await repo.saveDay(base().copyWith(latePrayers: ['fajr']));
      await settle();
      final n = remote.sentRows.length;
      await legacy('2026-12-10', ['fajr']); // e.g. crash before delete
      expect(await repo.migrateLegacyLateMarks(), 1);
      expect(await repo.migrateLegacyLateMarks(), 0);
      await settle();
      expect(remote.sentRows.length, n);
      expect(sync.pendingCount, 0);
    });

    test('an uncached date is sent as a late-only op; bad keys are dropped', () async {
      remote.migrated = true;
      await legacy('2026-12-08', ['maghrib', 'nope']);
      await store.put('settings', 'today.late.garbage', {'late': 5});
      expect(await repo.migrateLegacyLateMarks(), 1);
      await settle();
      expect(remote.sentRows.single, {
        'user_id': 'u1',
        'date': '2026-12-08',
        'late_prayers': ['maghrib'],
      });
      expect(store.keys('settings').where((k) => k.startsWith('today.late.')), isEmpty);
    });

    test('before the server migration they are parked, not lost', () async {
      await repo.saveDay(base());
      await settle();
      await legacy('2026-12-10', ['fajr']);
      await repo.migrateLegacyLateMarks();
      await settle();
      expect(repo.cachedDay(date).latePrayers, ['fajr']);
      expect(sync.parkedCount, 1);
      expect(sync.deadLetterCount, 0);
    });
  });
}
