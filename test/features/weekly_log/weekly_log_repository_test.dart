import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/weekly_log/data/supabase_weekly_log_repository.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

import '../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

PostgrestException _missingTable() => const PostgrestException(message: 'x', code: 'PGRST205');

void main() {
  late Directory dir;
  late LocalStore store;
  late FakeRemote remote;
  late SyncQueue queue;
  late SupabaseWeeklyLogRepository repo;
  final week = DateTime(2026, 12, 6);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_weekly_log_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = FakeRemote();
    queue = SyncQueue.withRemote(store, remote, random: Random(1));
    final auth = _MockAuth();
    when(() => auth.userId).thenReturn('u1');
    repo = SupabaseWeeklyLogRepository(
      // Never reached in these tests (no refresh()).
      SupabaseClient('http://127.0.0.1:9', 'test'),
      store,
      queue,
      auth,
      now: () => DateTime.utc(2026, 12, 11, 10),
    );
  });

  tearDown(() async {
    queue.dispose();
    await queue.flush();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle() async {
    await queue.flush();
    await queue.flush(force: true);
  }

  test('counters: cached at once; parked (not dead) while the table is missing', () async {
    remote.nextErrors.add(_missingTable());
    await repo.saveCounters(
      AreaCounterEntry(
        userId: '',
        weekStart: week,
        areaId: 'business',
        counts: const {'offers': 3},
      ),
    );
    await settle();
    expect(repo.cachedCounters().single.counts, {'offers': 3});
    expect(repo.cachedCounters().single.userId, 'u1');
    expect(queue.parkedCount, 1);
    expect(queue.deadLetterCount, 0);

    // A newer value for the same week + area replaces the parked op.
    await repo.saveCounters(
      AreaCounterEntry(
        userId: '',
        weekStart: week,
        areaId: 'business',
        counts: const {'offers': 4},
      ),
    );
    await settle();
    expect(queue.parkedCount, 1);
    expect(repo.cachedCounters().single.counts, {'offers': 4});
    expect(remote.calls, hasLength(1)); // the second was parked without a request
  });

  test('counters: sent with the composite key once the table exists', () async {
    await repo.saveCounters(
      AreaCounterEntry(
        userId: '',
        weekStart: week,
        areaId: 'content',
        counts: const {'videos': 2},
        note: 'الهوك بسؤال',
      ),
    );
    await settle();
    expect(queue.pendingCount, 0);
    expect(remote.sentRows.single, {
      'user_id': 'u1',
      'week_start': '2026-12-06',
      'area_id': 'content',
      'counts': {'videos': 2},
      'note': 'الهوك بسؤال',
    });
  });

  test('replaceWins edits in place, adds and deletes the difference', () async {
    await repo.replaceWins(week, [' صحيت للفجر ', '', 'بعت ٣ عروض']);
    await settle();
    final first = repo.cachedWins()..sort((a, b) => a.sort.compareTo(b.sort));
    expect(first.map((w) => (w.text, w.sort)), [('صحيت للفجر', 1), ('بعت ٣ عروض', 2)]);

    await repo.replaceWins(week, ['صحيت للفجر ٦ أيام']);
    await settle();
    final second = repo.cachedWins();
    expect(second, hasLength(1));
    expect(second.single.id, first.first.id); // same row, edited
    expect(second.single.text, 'صحيت للفجر ٦ أيام');
    expect(remote.calls.where((c) => c.startsWith('delete:wins:')), ['delete:wins:${first[1].id}']);
  });

  test('replaceWins leaves other weeks alone and keeps at most 3', () async {
    await repo.replaceWins(DateTime(2026, 11, 29), ['قديم']);
    await repo.replaceWins(week, ['١', '٢', '٣', '٤']);
    await settle();
    final mine = repo.cachedWins().where((w) => w.weekStart == week);
    expect(mine, hasLength(3));
    expect(repo.cachedWins(), hasLength(4));
  });

  test('body: one row per month, upserted on (user_id, month)', () async {
    await repo.saveBody(BodyCheckin(userId: '', month: DateTime(2027), weightKg: 82.5));
    await repo.saveBody(BodyCheckin(userId: '', month: DateTime(2027), weightKg: 82, energy: 7));
    await settle();
    final body = repo.cachedBody().single;
    expect(body.weightKg, 82);
    expect(body.energy, 7);
    expect(remote.sentRows.last['month'], '2027-01-01');
  });
}
