import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/habits/data/supabase_custom_habits_repository.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';

import '../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

/// A server without the custom habit tables (migration 20261208000300
/// not applied) until [migrated].
class _Remote extends FakeRemote {
  bool migrated = false;

  /// Migration 20261210000200 (weekdays, target, count).
  bool scheduleMigrated = false;

  void _check(String table) {
    if (!migrated && table.startsWith('habit')) {
      throw const PostgrestException(message: 'table not found', code: 'PGRST205');
    }
  }

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) async {
    calls.add('upsert:$table');
    _check(table);
    if (!scheduleMigrated && row.keys.any(['weekdays', 'target', 'count'].contains)) {
      throw const PostgrestException(message: 'column not found', code: 'PGRST204');
    }
    sentRows.add(row);
  }

  @override
  Future<void> delete(String table, Map<String, Object> match) async {
    calls.add('delete:$table:${match['habit_id']}:${match['date']}');
    _check(table);
  }
}

void main() {
  late Directory dir;
  late LocalStore store;
  late _Remote remote;
  late SyncQueue sync;
  late SupabaseCustomHabitsRepository repo;
  final auth = _MockAuth();

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_habits_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _Remote();
    sync = SyncQueue.withRemote(store, remote, now: () => DateTime(2026, 12, 10, 12));
    when(() => auth.userId).thenReturn('u1');
    repo = SupabaseCustomHabitsRepository(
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

  final habit = CustomHabit(
    id: 'h1',
    userId: 'u1',
    title: 'قراءة',
    createdAt: DateTime.utc(2026, 12, 8),
  );

  test('writes park while the tables are missing, nothing dead-letters', () async {
    await repo.saveHabit(habit);
    await repo.setDone('h1', DateTime(2026, 12, 9), done: true);
    await repo.setDone('h1', DateTime(2026, 12, 10), done: true);
    await repo.setDone('h1', DateTime(2026, 12, 10), done: false);
    await settle();

    // The cache is the truth meanwhile.
    expect(repo.cachedHabits().single.title, 'قراءة');
    expect(repo.cachedChecks().map((c) => c.date), [DateTime(2026, 12, 9)]);
    expect(sync.deadLetterCount, 0);
    expect(sync.pendingCount, 0);
    // habit + check of the 9th + the 10th's latest op (its delete).
    expect(sync.parkedCount, 3);
  });

  test('after the migration the parked ops replay in order', () async {
    await repo.saveHabit(habit);
    await repo.setDone('h1', DateTime(2026, 12, 9), done: true);
    await settle();
    expect(sync.parkedCount, 2);

    remote.migrated = true;
    // A new process start unparks (simulated with a fresh queue).
    sync.dispose();
    final next = SyncQueue.withRemote(store, remote, now: () => DateTime(2026, 12, 10, 13));
    await next.flush(force: true);
    expect(next.parkedCount, 0);
    expect(next.pendingCount, 0);
    expect(remote.sentRows.last, {'user_id': 'u1', 'habit_id': 'h1', 'date': '2026-12-09'});
    next.dispose();
  });

  group('schedule + counts before migration 20261210000200', () {
    setUp(() => remote.migrated = true);

    test('a plain habit never waits on the new columns', () async {
      await repo.saveHabit(habit);
      await repo.setDone('h1', DateTime(2026, 12, 9), done: true);
      await settle();
      expect(sync.parkedCount, 0);
      expect(remote.sentRows.first.containsKey('weekdays'), isFalse);
      expect(remote.sentRows.last.containsKey('count'), isFalse);
    });

    test('the base row syncs now, the schedule parks and replays later', () async {
      await repo.saveHabit(habit.copyWith(weekdays: 32, target: 10));
      await settle();
      expect(remote.sentRows.single, isNot(contains('weekdays')));
      expect(sync.parkedCount, 1);
      expect(sync.deadLetterCount, 0);

      remote.scheduleMigrated = true;
      sync.dispose();
      final next = SyncQueue.withRemote(store, remote, now: () => DateTime(2026, 12, 10, 13));
      await next.flush(force: true);
      expect(next.parkedCount, 0);
      expect(remote.sentRows.last['weekdays'], 32);
      expect(remote.sentRows.last['title'], 'قراءة'); // full row: title is not null
      next.dispose();
    });

    test('a count below target is local progress: no "done" row on the server', () async {
      final day = DateTime(2026, 12, 9);
      await repo.setCount('h1', day, 4, target: 10);
      await settle();
      expect(repo.cachedChecks().single.count, 4);
      expect(remote.sentRows, isEmpty); // the delete went, the count parked
      expect(sync.parkedCount, 1);

      await repo.setCount('h1', day, 10, target: 10);
      await settle();
      expect(remote.sentRows.single, {'user_id': 'u1', 'habit_id': 'h1', 'date': '2026-12-09'});
      // Newest count replaces the parked one.
      expect(sync.parkedCount, 1);
      expect(sync.deadLetterCount, 0);
    });

    test('a pull without the new columns keeps the cached ones', () {
      final cached = habit.copyWith(weekdays: 32, target: 10).toJson();
      final server = habit.copyWith(title: 'جديد').toJson()
        ..remove('weekdays')
        ..remove('target');
      final merged = CustomHabit.fromJson(
        SupabaseCustomHabitsRepository.keepGated(server, cached, CustomHabit.gatedColumns),
      );
      expect(merged.title, 'جديد');
      expect(merged.weekdays, 32);
      expect(merged.target, 10);
      // After the migration the server's own values win.
      final after = SupabaseCustomHabitsRepository.keepGated(
        habit.toJson(),
        cached,
        CustomHabit.gatedColumns,
      );
      expect(after['weekdays'], CustomHabit.everyDay);
    });
  });
}
