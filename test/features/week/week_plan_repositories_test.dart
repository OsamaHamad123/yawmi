import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/backup/domain/backup_format.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/week/data/supabase_tasks_repository.dart';
import 'package:yawmi/features/week/data/supabase_week_focus_repository.dart';
import 'package:yawmi/features/week/domain/week_plan.dart';

import '../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

PostgrestException _missingTable() => const PostgrestException(message: 'x', code: 'PGRST205');

/// H3 (move a free task to next week) and H6 (the weekly plan): offline
/// first, through the real LocalStore + SyncQueue.
void main() {
  late Directory dir;
  late LocalStore store;
  late FakeRemote remote;
  late SyncQueue queue;
  late SupabaseWeekFocusRepository plans;
  late SupabaseTasksRepository tasks;
  final week = DateTime(2026, 12, 6);
  final next = DateTime(2026, 12, 13);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_week_plan_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = FakeRemote();
    queue = SyncQueue.withRemote(store, remote, random: Random(1));
    final auth = _MockAuth();
    when(() => auth.userId).thenReturn('u1');
    // Never reached in these tests (no refresh()).
    final client = SupabaseClient('http://127.0.0.1:9', 'test');
    plans = SupabaseWeekFocusRepository(client, store, queue, auth);
    tasks = SupabaseTasksRepository(client, store, queue, auth);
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

  test('plan: cached at once; parked (not dead) while week_plans is missing', () async {
    remote.nextErrors.add(_missingTable());
    await plans.save(next, ['a', 'b', 'a', 'c', 'd']);
    await settle();
    // Duplicates dropped, at most 3, order kept.
    expect(plans.cached(next)!.focusItemIds, ['a', 'b', 'c']);
    expect(plans.cached(week), isNull);
    expect(queue.parkedCount, 1);
    expect(queue.deadLetterCount, 0);
  });

  test('plan: upserted on (user_id, week_start) once the table exists', () async {
    await plans.save(next, ['a', 'b']);
    await settle();
    expect(queue.pendingCount, 0);
    expect(remote.sentRows.single, {
      'user_id': 'u1',
      'week_start': '2026-12-13',
      'focus_item_ids': ['a', 'b'],
    });
  });

  test('moveToWeek: the task leaves this week, only week_start is sent', () async {
    final t = await tasks.add(weekStart: week, title: 'اتصل بالمحاسب');
    await settle();
    final moved = await tasks.moveToWeek(t, next);
    await settle();
    expect(moved.weekStart, next);
    expect(tasks.cachedForWeek(week), isEmpty);
    expect(tasks.cachedForWeek(next).single.title, 'اتصل بالمحاسب');
    expect(remote.sentRows.last, {'id': t.id, 'user_id': 'u1', 'week_start': '2026-12-13'});

    // Undo = move it back.
    await tasks.moveToWeek(t, week);
    expect(tasks.cachedForWeek(week).single.id, t.id);
    expect(tasks.cachedForWeek(next), isEmpty);
  });

  test('week_plans is in the backup (optional) and has a cache box', () {
    final table = BackupFormat.tables.singleWhere((t) => t.name == 'week_plans');
    expect(table.onConflict, 'user_id,week_start');
    expect(table.optional, isTrue);
    expect(LocalStore.boxes, contains('week_plans'));
  });

  test('focusItems keeps the picked order and skips unknown ids', () {
    const a = RoadmapItem(id: 'a', areaId: 'religion', kind: RoadmapKind.week, title: 'أ');
    const b = RoadmapItem(id: 'b', areaId: 'health', kind: RoadmapKind.week, title: 'ب');
    expect(WeekPlan.focusItems([a, b], ['b', 'gone', 'a']), [b, a]);
    expect(WeekPlan.focusItems([a, b], null), isEmpty);
  });
}
