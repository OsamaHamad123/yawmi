import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';

import 'fake_sync_remote.dart';

PostgrestException pg(String code) => PostgrestException(message: 'x', code: code);

void main() {
  late Directory dir;
  late LocalStore store;
  late FakeRemote remote;
  late DateTime now;

  SyncQueue queue() {
    final q = SyncQueue.withRemote(
      store,
      remote,
      now: () => now,
      random: Random(1),
      maxUnknownAttempts: 3,
    );
    addTearDown(() async {
      q.dispose();
      await q.flush(); // let a running flush finish before Hive closes
    });
    return q;
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_sync_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = FakeRemote();
    now = DateTime(2026, 12, 10, 12);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle(SyncQueue q) async {
    // Let the unawaited flush started by enqueue finish.
    await q.flush();
    await q.flush(force: true);
  }

  test('sends ops in enqueue order and empties the queue', () async {
    final q = queue();
    await q.upsert('expenses', {'id': 'a'});
    await q.delete('expenses', {'id': 'a'});
    await q.upsert('expenses', {'id': 'b'});
    await settle(q);
    expect(remote.calls, ['upsert:expenses:a', 'delete:expenses:a', 'upsert:expenses:b']);
    expect(q.pendingCount, 0);
    q.dispose();
  });

  test('order is a persisted counter, not the wall clock', () async {
    remote.currentUserId = null; // hold everything
    var q = queue();
    now = DateTime(2030); // clock jumps forward…
    await q.upsert('expenses', {'id': 'a'});
    now = DateTime(2020); // …then backwards
    await q.delete('expenses', {'id': 'a'});
    q.dispose();
    // "Restart": a new queue reads the counter from the meta box.
    q = queue();
    await q.upsert('expenses', {'id': 'b'});
    remote.currentUserId = 'u1';
    await settle(q);
    expect(remote.calls, ['upsert:expenses:a', 'delete:expenses:a', 'upsert:expenses:b']);
    q.dispose();
  });

  test('legacy (pre-v2) ops without seq are sent first', () async {
    await store.put('sync_queue', '1765000000000000_x', {
      'table': 'days',
      'action': 'upsert',
      'row': {'date': 'legacy'},
    });
    final q = queue();
    await q.upsert('days', {'date': 'new'});
    await settle(q);
    expect(remote.calls, ['upsert:days:legacy', 'upsert:days:new']);
    q.dispose();
  });

  for (final code in ['503', '500', '429', '408', 'PGRST000', 'PGRST003', '40001', '57014', null]) {
    test('transient error $code keeps the op and backs off', () async {
      final q = queue();
      remote.nextErrors.add(PostgrestException(message: 'x', code: code));
      await q.upsert('days', {'date': 'd1'});
      await q.flush();
      expect(q.pendingCount, 1);
      expect(q.deadLetterCount, 0);
      expect(q.status.retryAt, isNotNull);
      // Backing off: a non-forced flush does not hit the network.
      remote.calls.clear();
      await q.flush();
      expect(remote.calls, isEmpty);
      // After the backoff it goes through.
      now = now.add(SyncQueue.maxBackoff);
      await q.flush();
      expect(q.pendingCount, 0);
      expect(q.status.retryAt, isNull);
      q.dispose();
    });
  }

  test('network errors (non-Postgrest) are retried, never dropped', () async {
    final q = queue();
    remote.nextErrors.addAll([const SocketException('offline'), TimeoutException('t')]);
    await q.upsert('days', {'date': 'd1'});
    await q.flush();
    await q.flush(force: true);
    expect(q.pendingCount, 1);
    await q.flush(force: true);
    expect(q.pendingCount, 0);
    q.dispose();
  });

  test('a failure stops the pass so later ops keep their order', () async {
    final q = queue();
    remote.currentUserId = null;
    await q.upsert('days', {'date': 'd1'});
    await q.upsert('days', {'date': 'd2'});
    remote.currentUserId = 'u1';
    remote.nextErrors.add(pg('503'));
    await q.flush(force: true);
    expect(remote.calls, ['upsert:days:d1']);
    expect(q.pendingCount, 2);
    q.dispose();
  });

  for (final code in ['PGRST301', 'PGRST303', '401']) {
    test('auth error $code refreshes the session and retries once', () async {
      final q = queue();
      remote.nextErrors.add(pg(code));
      await q.upsert('days', {'date': 'd1'});
      await q.flush();
      expect(remote.refreshes, 1);
      expect(remote.calls, ['upsert:days:d1', 'upsert:days:d1']);
      expect(q.pendingCount, 0);
      q.dispose();
    });
  }

  test('auth error that survives the refresh is kept for later', () async {
    final q = queue();
    remote.nextErrors.addAll([pg('PGRST301'), pg('PGRST301')]);
    await q.upsert('days', {'date': 'd1'});
    await q.flush();
    expect(q.pendingCount, 1);
    expect(q.deadLetterCount, 0);
    q.dispose();
  });

  for (final code in ['23505', '23514', '22P02', '42501', 'PGRST204', '400']) {
    test('permanent error $code moves the op to dead letters', () async {
      final q = queue();
      remote.currentUserId = null;
      await q.upsert('expenses', {'id': 'bad'});
      await q.upsert('expenses', {'id': 'good'});
      remote.currentUserId = 'u1';
      remote.nextErrors.add(pg(code));
      await q.flush(force: true);
      // The bad op does not block the good one.
      expect(remote.calls, ['upsert:expenses:bad', 'upsert:expenses:good']);
      expect(q.pendingCount, 0);
      final dead = q.deadLetters().single;
      expect(dead.table, 'expenses');
      expect(dead.reason, SyncErrorKind.permanent);
      q.dispose();
    });
  }

  test('unknown errors are retried up to the cap, then dead-lettered', () async {
    final q = queue();
    remote.nextErrors.addAll([pg('ZZ999'), pg('ZZ999'), pg('ZZ999')]);
    await q.upsert('days', {'date': 'd1'});
    await q.flush();
    await q.flush(force: true);
    expect(q.pendingCount, 1);
    await q.flush(force: true);
    expect(q.pendingCount, 0);
    expect(q.deadLetters().single.reason, SyncErrorKind.unknown);
    q.dispose();
  });

  test('dead letters can be retried or discarded', () async {
    final q = queue();
    remote.nextErrors.add(pg('23505'));
    await q.upsert('expenses', {'id': 'a'});
    await q.flush();
    final id = q.deadLetters().single.id;
    await q.retryDeadLetter(id);
    await settle(q);
    expect(q.deadLetterCount, 0);
    expect(q.pendingCount, 0);
    expect(remote.calls, ['upsert:expenses:a', 'upsert:expenses:a']);

    remote.nextErrors.add(pg('23505'));
    await q.upsert('expenses', {'id': 'b'});
    await q.flush();
    await q.discardDeadLetter(q.deadLetters().single.id);
    expect(q.deadLetterCount, 0);
    q.dispose();
  });

  test('an op enqueued during a flush is sent by that same flush', () async {
    final q = queue();
    remote.gate = Completer<void>();
    await q.upsert('days', {'date': 'd1'}); // flush starts, blocks on gate
    final running = q.flush();
    await q.upsert('days', {'date': 'd2'}); // joins the running flush
    remote.gate!.complete();
    remote.gate = null;
    await running;
    expect(remote.calls, ['upsert:days:d1', 'upsert:days:d2']);
    expect(q.pendingCount, 0);
    q.dispose();
  });

  test('ops of another account are held, not sent and not deleted', () async {
    final q = queue();
    remote.nextErrors.add(pg('503')); // u1 is offline: the op stays queued
    await q.upsert('days', {'user_id': 'u1', 'date': 'mine'});
    await q.flush();
    expect(q.pendingCount, 1);
    remote.calls.clear();
    remote.currentUserId = 'u2';
    await q.flush(force: true);
    expect(remote.calls, isEmpty, reason: "never sent under u2's session");
    expect(q.pendingCount, 1);
    expect(q.pendingValues('days', 'date'), isEmpty, reason: 'not pending for u2');
    remote.currentUserId = 'u1';
    expect(q.pendingValues('days', 'date'), {'mine'});
    await q.flush(force: true);
    expect(q.pendingCount, 0);
  });

  test('rows written before the session was ready get the real user id', () async {
    final q = queue();
    remote.currentUserId = null;
    await q.upsert('days', {'user_id': '', 'date': 'd1'});
    remote.currentUserId = 'u1';
    await q.flush(force: true);
    expect(remote.sentRows.single['user_id'], 'u1');
    q.dispose();
  });

  test('pendingValues is per table and column', () async {
    final q = queue();
    remote.currentUserId = null;
    await q.upsert('expenses', {'id': 'a'});
    await q.delete('expenses', {'id': 'b'});
    await q.upsert('days', {'date': '2026-12-10'});
    expect(q.pendingValues('expenses', 'id'), {'a', 'b'});
    expect(q.isPending('days', 'date', '2026-12-10'), isTrue);
    expect(q.isPending('days', 'date', '2026-12-11'), isFalse);
    q.dispose();
  });

  test('backoff grows exponentially and is capped at 5 minutes', () async {
    final q = queue();
    final delays = <Duration>[];
    remote.nextErrors.addAll(List.filled(12, pg('503')));
    await q.upsert('days', {'date': 'd1'});
    await q.flush();
    delays.add(q.status.retryAt!.difference(now));
    for (var i = 0; i < 10; i++) {
      await q.flush(force: true);
      delays.add(q.status.retryAt!.difference(now));
    }
    expect(delays.first, lessThan(const Duration(seconds: 3)));
    expect(delays[3], greaterThan(delays[1]));
    expect(delays.last, lessThanOrEqualTo(const Duration(minutes: 6)));
    expect(delays.last, greaterThanOrEqualTo(const Duration(minutes: 4)));
    q.dispose();
  });

  test('sign-out style clearAll keeps the queue', () async {
    final q = queue();
    remote.currentUserId = null;
    await q.upsert('days', {'date': 'd1'});
    await store.put('days', 'd1', {'x': 1});
    await store.clearAll(keep: LocalStore.syncBoxes);
    expect(q.pendingCount, 1);
    expect(store.get('days', 'd1'), isNull);
    q.dispose();
  });

  group('ops needing a column that may not exist yet', () {
    test('an untagged op with an unknown column still dead-letters', () async {
      final q = queue();
      remote.nextErrors.add(pg('PGRST204'));
      await q.upsert('days', {'date': 'd1', 'x': 1}, onConflict: 'user_id,date');
      await settle(q);
      expect(q.deadLetterCount, 1);
      expect(q.parkedCount, 0);
      q.dispose();
    });

    test('a tagged op parks on 42703 and does not block later ops', () async {
      final q = queue();
      remote.nextErrors.add(pg('42703'));
      await q.upsert(
        'days',
        {
          'date': 'd1',
          'late_prayers': ['fajr'],
        },
        onConflict: 'user_id,date',
        requiresColumn: 'late_prayers',
      );
      await q.upsert('days', {'date': 'd1', 'gym': true}, onConflict: 'user_id,date');
      await settle(q);
      expect(q.parkedCount, 1);
      expect(q.deadLetterCount, 0);
      expect(q.pendingCount, 0);
      expect(remote.sentRows.single, {'date': 'd1', 'gym': true});
      q.dispose();
    });

    test('other errors on a tagged op follow the normal rules', () async {
      final q = queue();
      remote.nextErrors.add(pg('23514')); // check violation
      await q.upsert(
        'days',
        {
          'date': 'd1',
          'late_prayers': ['x'],
        },
        onConflict: 'user_id,date',
        requiresColumn: 'late_prayers',
      );
      await settle(q);
      expect(q.deadLetterCount, 1);
      expect(q.parkedCount, 0);
      q.dispose();
    });

    test(
      'a missing table (PGRST205) parks a tagged upsert and delete',
      () async {
        final q = queue();
        remote.nextErrors.add(pg('PGRST205'));
        await q.upsert(
          'receivables',
          {'id': 'r1', 'amount': 5},
          onConflict: 'id',
          requiresColumn: 'id',
        );
        await settle(q);
        expect(q.parkedCount, 1);
        expect(q.deadLetterCount, 0);
        // The delete of the same row replaces the parked upsert (newest wins)
        // and is itself parked without a request (table known missing).
        await q.delete('receivables', {'id': 'r1'}, requiresColumn: 'id');
        await settle(q);
        expect(q.parkedCount, 1);
        expect(q.deadLetterCount, 0);
        expect(remote.calls, ['upsert:receivables:r1']);
        q.dispose();
      },
    );

    test('parked composite-key deletes keep one entry per row', () async {
      final q = queue();
      remote.nextErrors.add(pg('PGRST205'));
      // Two checks of a habit (pk user_id, habit_id, date) unchecked while
      // the table is missing: both deletes must survive until replay.
      await q.delete('habit_checks', {
        'habit_id': 'h1',
        'date': '2026-12-08',
      }, requiresColumn: 'habit_id');
      await q.delete('habit_checks', {
        'habit_id': 'h1',
        'date': '2026-12-09',
      }, requiresColumn: 'habit_id');
      await settle(q);
      expect(q.parkedCount, 2);
      // A newer upsert of one of those rows replaces its parked delete.
      await q.upsert(
        'habit_checks',
        {'habit_id': 'h1', 'date': '2026-12-09'},
        onConflict: 'user_id,habit_id,date',
        requiresColumn: 'habit_id',
      );
      await settle(q);
      expect(q.parkedCount, 2);
      q.dispose();
    });

    test('a delete drops parked upserts of the same row', () async {
      final q = queue();
      remote.nextErrors.add(pg('PGRST204'));
      await q.upsert(
        'expenses',
        {'id': 'e1', 'is_work': true},
        onConflict: 'id',
        requiresColumn: 'is_work',
      );
      await settle(q);
      expect(q.parkedCount, 1);
      await q.delete('expenses', {'id': 'e1'});
      await settle(q);
      // Replaying the parked upsert later would resurrect the expense.
      expect(q.parkedCount, 0);
      expect(remote.calls.last, 'delete:expenses:e1');
      q.dispose();
    });

    test("another account's parked op is not sent", () async {
      var q = queue();
      remote.nextErrors.add(pg('PGRST204'));
      await q.upsert(
        'days',
        {
          'date': 'd1',
          'late_prayers': ['fajr'],
        },
        onConflict: 'user_id,date',
        requiresColumn: 'late_prayers',
      );
      await settle(q);
      q.dispose();
      remote.currentUserId = 'u2';
      q = queue();
      await settle(q);
      expect(remote.sentRows, isEmpty);
      expect(q.pendingCount, 1); // back in the queue, held for u1
      q.dispose();
    });
  });
}
