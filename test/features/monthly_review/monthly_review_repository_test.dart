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
import 'package:yawmi/features/monthly_review/data/supabase_monthly_review_repository.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review.dart';

import '../../core/sync/fake_sync_remote.dart';

class _MockAuth extends Mock implements AuthRepository {}

PostgrestException _missingTable() => const PostgrestException(message: 'x', code: 'PGRST205');

void main() {
  late Directory dir;
  late LocalStore store;
  late FakeRemote remote;
  late SyncQueue queue;
  late SupabaseMonthlyReviewRepository repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_monthly_review_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = FakeRemote();
    queue = SyncQueue.withRemote(store, remote, random: Random(1));
    final auth = _MockAuth();
    when(() => auth.userId).thenReturn('u1');
    repo = SupabaseMonthlyReviewRepository(
      // Never reached in these tests (no refresh()).
      SupabaseClient('http://127.0.0.1:9', 'test'),
      store,
      queue,
      auth,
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

  test('cached at once; parked (not dead) while the table is missing', () async {
    remote.nextErrors.add(_missingTable());
    await repo.save(
      MonthlyReview(userId: '', month: DateTime(2026, 12, 25), ratings: const {'health': 6}),
    );
    await settle();
    final cached = repo.cached().single;
    expect(cached.month, DateTime(2026, 12)); // normalized to the 1st
    expect(cached.userId, 'u1');
    expect(queue.parkedCount, 1);
    expect(queue.deadLetterCount, 0);

    await repo.save(
      MonthlyReview(userId: '', month: DateTime(2026, 12), ratings: const {'health': 7}),
    );
    await settle();
    expect(queue.parkedCount, 1); // newest per month replaces the parked op
    expect(repo.cached().single.ratings, {'health': 7});
  });

  test('sent on (user_id, month); trims text, drops ratings out of 1..10', () async {
    await repo.save(
      MonthlyReview(
        userId: '',
        month: DateTime(2027),
        ratings: const {'religion': 8, 'money': 0, 'tech': 11},
        best: '  الفجر بالجماعة  ',
        oneChange: '   ',
      ),
    );
    await settle();
    expect(queue.pendingCount, 0);
    expect(remote.sentRows.single, {
      'user_id': 'u1',
      'month': '2027-01-01',
      'ratings': {'religion': 8},
      'best': 'الفجر بالجماعة',
      'one_change': null,
    });
  });

  test('long text is capped at the server limit', () async {
    await repo.save(MonthlyReview(userId: '', month: DateTime(2027), best: 'ا' * 400));
    expect(repo.cached().single.best!.length, MonthlyReview.maxText);
  });

  test('is in the backup, optional, keyed like the table', () {
    final t = BackupFormat.tables.singleWhere((t) => t.name == 'monthly_reviews');
    expect(t.onConflict, 'user_id,month');
    expect(t.optional, isTrue);
    expect(LocalStore.boxes, contains('monthly_reviews'));
  });
}
