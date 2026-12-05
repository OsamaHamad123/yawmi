import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/quran/data/supabase_quran_repository.dart';
import 'package:yawmi/features/quran/domain/hifz_week.dart';
import 'package:yawmi/features/quran/domain/khatma.dart';

import '../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

/// A server that may not have the Quran tables yet (migration 20261208000200).
class _SchemaRemote extends FakeRemote {
  bool migrated = false;

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) async {
    if (!migrated && const {'quran_progress', 'hifz_weeks'}.contains(table)) {
      calls.add('upsert:$table:missing');
      throw PostgrestException(
        message: "Could not find the table 'public.$table' in the schema cache",
        code: 'PGRST205',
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
  late SupabaseQuranRepository repo;
  final auth = _MockAuth();
  var now = DateTime(2026, 12, 10, 21);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_quran_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _SchemaRemote();
    now = DateTime(2026, 12, 10, 21);
    sync = SyncQueue.withRemote(store, remote, now: () => now);
    when(() => auth.userId).thenReturn('u1');
    repo = SupabaseQuranRepository(SupabaseClient('http://localhost', 'test'), store, sync, auth);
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

  test('before the migration: cached, parked (not dead), newest wins', () async {
    final start = Khatma.start('u1', DateTime(2026, 12, 10), page: 50);
    await repo.saveProgress(start);
    await repo.saveProgress(start.copyWith(currentPage: 55));
    await repo.saveHifzWeek(HifzWeek(userId: 'u1', weekStart: DateTime(2026, 12, 6), surah: 67));
    await settle();

    expect(repo.cachedProgress()!.currentPage, 55);
    expect(repo.cachedHifzWeeks().single.surah, 67);
    expect(sync.deadLetterCount, 0);
    expect(sync.pendingCount, 0);
    expect(sync.parkedCount, 2); // one per row: page 50 was replaced by 55

    // Migration applied; the next app start replays the parked writes.
    remote.migrated = true;
    now = now.add(SyncQueue.parkRecheck + const Duration(minutes: 1));
    await settle();
    expect(sync.parkedCount, 0);
    final sent = remote.sentRows;
    expect(sent.where((r) => r['current_page'] == 55), hasLength(1));
    expect(sent.where((r) => r['current_page'] == 50), isEmpty);
    expect(sent.where((r) => r['surah'] == 67).single['week_start'], '2026-12-06');
  });
}
