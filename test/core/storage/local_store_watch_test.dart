import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/storage/local_store.dart';

void main() {
  late Directory dir;
  late LocalStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_watch_test');
    store = LocalStore();
    await store.initForTest(dir.path);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('watch fires on put, delete and the sign-out wipe of watched boxes only', () async {
    var events = 0;
    final sub = store.watch(const ['expenses', 'income']).listen((_) => events++);

    await store.put('expenses', 'e1', {'amount': 1});
    await store.put('income', 'i1', {'amount': 2});
    await store.put('days', '2026-12-10', {'gym': true}); // not watched
    await store.delete('expenses', 'e1');
    await store.clearAll(keep: LocalStore.syncBoxes); // sign-out: i1 removed
    await Future<void>.delayed(Duration.zero);

    expect(events, 4);
    await sub.cancel();

    await store.put('expenses', 'e2', {'amount': 3});
    await Future<void>.delayed(Duration.zero);
    expect(events, 4, reason: 'no events after cancel');
  });
}
