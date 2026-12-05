import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/background/main_isolate_bridge.dart';

void main() {
  test('a background isolate reaches the main handler and gets its answer', () async {
    final seen = <Map<String, Object?>>[];
    MainIsolateBridge.listen((m) async {
      seen.add(m);
      return m['type'] == 'known';
    });

    // Real isolate, like the workmanager / notification-action ones.
    final known = await Isolate.run(() => MainIsolateBridge.send({'type': 'known'}));
    final unknown = await Isolate.run(() => MainIsolateBridge.send({'type': 'other'}));

    expect(known, isTrue);
    expect(unknown, isFalse);
    expect(seen.map((m) => m['type']), ['known', 'other']);
  });

  test('a handler that never answers times out as "not handled"', () async {
    MainIsolateBridge.listen((_) => Future<bool>.delayed(const Duration(seconds: 5), () => true));
    final ok = await MainIsolateBridge.send(
      {'type': 'slow'},
      timeout: const Duration(milliseconds: 50),
    );
    expect(ok, isFalse);
  });
}
