import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/core/sync/sync_remote.dart';
import 'package:yawmi/features/settings/presentation/sync_cubit.dart';

class _FakeRemote implements SyncRemote {
  bool offline = false;
  final sent = <String>[];

  @override
  String? get currentUserId => 'u1';

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) async {
    if (offline) throw const SocketException('offline');
    sent.add(table);
  }

  @override
  Future<void> delete(String table, Map<String, Object> match) async {
    if (offline) throw const SocketException('offline');
    sent.add(table);
  }

  @override
  Future<void> refreshSession() async {}
}

void main() {
  late Directory dir;
  late LocalStore store;
  late _FakeRemote remote;
  late SyncQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_sync_section_');
    store = LocalStore();
    await store.initForTest(dir.path);
    remote = _FakeRemote();
    queue = SyncQueue.withRemote(store, remote);
  });

  tearDown(() async {
    queue.dispose();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> seedDeadLetter() => store.put(SyncQueue.deadBox, 'op_000000000001', {
        'table': 'expenses',
        'action': 'upsert',
        'row': {'id': 'e1'},
        'seq': 1,
        'uid': 'u1',
        'reason': 'constraint',
        'error': 'check violation',
        'failed_at': DateTime.utc(2026, 12, 5).toIso8601String(),
      });

  test('shows pending writes and dead letters', () async {
    await store.put(SyncQueue.queueBox, 'op_000000000002', {
      'table': 'days',
      'action': 'upsert',
      'row': {'date': '2026-12-05'},
      'seq': 2,
      'uid': 'u1',
    });
    await seedDeadLetter();
    final cubit = SyncSectionCubit(queue);
    expect(cubit.state.pending, 1);
    expect(cubit.state.deadLetters.single.table, 'expenses');
    expect(cubit.state.unsent, 2);
    await cubit.close();
  });

  test('retry sends a dead letter again; discard drops it', () async {
    await seedDeadLetter();
    final cubit = SyncSectionCubit(queue);
    await cubit.retry('op_000000000001');
    await queue.flush(force: true);
    await Future<void>.delayed(Duration.zero); // status events are async
    expect(remote.sent, ['expenses']);
    expect(cubit.state.deadLetters, isEmpty);
    expect(cubit.state.pending, 0);

    await seedDeadLetter();
    await cubit.discard('op_000000000001');
    expect(cubit.state.deadLetters, isEmpty);
    expect(remote.sent, ['expenses']); // not sent again
    await cubit.close();
  });

  test('flushBeforeSignOut sends what it can, then reports what is left', () async {
    final cubit = SyncSectionCubit(queue);
    await queue.upsert('days', {'date': '2026-12-05'});
    expect(await cubit.flushBeforeSignOut(), 0);

    remote.offline = true;
    await queue.upsert('days', {'date': '2026-12-06'});
    expect(await cubit.flushBeforeSignOut(), 1);
    expect(cubit.state.flushing, isFalse);
    await cubit.close();
  });
}
