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

void main() {
  late Directory dir;
  late LocalStore store;
  late FakeRemote remote;
  late SyncQueue sync;
  late SupabaseDayRepository repo;
  final auth = _MockAuth();
  final date = DateTime(2026, 12, 10);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_day_repo_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = FakeRemote();
    sync = SyncQueue.withRemote(store, remote);
    when(() => auth.userId).thenReturn('u1');
    // The client is never hit by saveDay (writes go through the queue).
    repo = SupabaseDayRepository(SupabaseClient('http://localhost', 'test'), store, sync, auth);
  });

  tearDown(() async {
    sync.dispose();
    await sync.flush();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('first save of a day sends the whole row', () async {
    await repo.saveDay(DayLog.empty('u1', date).copyWith(fajr: true));
    await sync.flush();
    final sent = remote.sentRows.single;
    expect(sent['fajr'], isTrue);
    expect(sent.containsKey('quran_pages'), isTrue);
  });

  test('later saves send only the changed columns + keys (field-level LWW)', () async {
    final day = DayLog.empty('u1', date).copyWith(fajr: true);
    await repo.saveDay(day);
    await repo.saveDay(day.copyWith(quranPages: 3));
    await sync.flush();
    expect(remote.sentRows.last, {'user_id': 'u1', 'date': '2026-12-10', 'quran_pages': 3});
  });

  test('a save that changes nothing enqueues nothing', () async {
    final day = DayLog.empty('u1', date).copyWith(gym: true);
    await repo.saveDay(day);
    await sync.flush();
    await repo.saveDay(day);
    expect(sync.pendingCount, 0);
    expect(remote.sentRows, hasLength(1));
  });

  test('the cache always holds the full row', () async {
    final day = DayLog.empty('u1', date).copyWith(fajr: true);
    await repo.saveDay(day);
    await repo.saveDay(day.copyWith(isha: true));
    final cached = repo.cachedDay(date);
    expect(cached.fajr, isTrue);
    expect(cached.isha, isTrue);
  });
}
