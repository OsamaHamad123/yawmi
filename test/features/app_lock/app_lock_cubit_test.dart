import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/app_lock/domain/app_lock_policy.dart';
import 'package:yawmi/features/app_lock/domain/biometric_gate.dart';
import 'package:yawmi/features/app_lock/presentation/app_lock_cubit.dart';

class _FakeGate implements BiometricGate {
  bool available = true;
  bool answer = true;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return answer;
  }
}

void main() {
  late Directory dir;
  late LocalStore store;
  late _FakeGate gate;
  late DateTime now;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_app_lock');
    store = LocalStore();
    await store.initForTest(dir.path);
    gate = _FakeGate();
    now = DateTime(2026, 12, 5, 9);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  AppLockCubit build() => AppLockCubit(store, gate, now: () => now);

  test('policy: 5 minutes in the background, not less', () {
    final t = DateTime(2026, 12, 5, 9);
    bool lock(Duration away) => AppLockPolicy.lockOnResume(
      enabled: true,
      backgroundedAt: t,
      now: t.add(away),
    );
    expect(lock(const Duration(minutes: 4, seconds: 59)), isFalse);
    expect(lock(const Duration(minutes: 5)), isTrue);
    expect(
      AppLockPolicy.lockOnResume(
        enabled: false,
        backgroundedAt: t,
        now: t.add(const Duration(hours: 1)),
      ),
      isFalse,
    );
  });

  test('off by default: never locks', () async {
    final c = build();
    expect(c.state.locked, isFalse);
    await c.start();
    expect(gate.prompts, 0);
  });

  test('enabling asks once; cold start is locked from the first frame, then unlocks', () async {
    expect(await build().setEnabled(on: true), isTrue);
    expect(gate.prompts, 1);

    final c = build(); // next cold start
    expect(c.state.locked, isTrue);
    await c.start();
    expect(c.state.locked, isFalse);
    expect(gate.prompts, 2);
  });

  test('a cancelled prompt keeps the lock; the button retries', () async {
    await build().setEnabled(on: true);
    gate.answer = false;
    final c = build();
    await c.start();
    expect(c.state.locked, isTrue);
    gate.answer = true;
    await c.unlock();
    expect(c.state.locked, isFalse);
  });

  test('no biometrics / screen lock: cannot enable, and an old "on" unlocks silently', () async {
    gate.available = false;
    expect(await build().setEnabled(on: true), isFalse);
    expect(build().state.enabled, isFalse);

    await store.put('meta', 'app_lock', {
      'v': true,
    }); // enabled on an older setup
    final c = build();
    await c.start();
    expect(c.state.locked, isFalse);
    expect(gate.prompts, 0);
  });

  test(
    'relocks after 5 min in the background, not after a quick switch',
    () async {
      await build().setEnabled(on: true);
      final c = build();
      await c.start();
      final prompts = gate.prompts;

      c.onBackground();
      now = now.add(const Duration(minutes: 1));
      await c.onResume();
      expect(gate.prompts, prompts);
      expect(c.state.locked, isFalse);

      c.onBackground();
      now = now.add(const Duration(minutes: 6));
      gate.answer = false;
      await c.onResume();
      expect(gate.prompts, prompts + 1);
      expect(c.state.locked, isTrue);
    },
  );

  test('a wiped choice (account deleted) is picked up on resume', () async {
    await build().setEnabled(on: true);
    final c = build();
    await c.start();
    await store.clearAll();
    await c.onResume();
    expect(c.state.enabled, isFalse);
  });
}
