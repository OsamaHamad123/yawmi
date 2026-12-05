import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_prefs.dart';
import 'package:yawmi/features/ramadan/presentation/ramadan_settings_cubit.dart';
import 'package:yawmi/features/ramadan/presentation/ramadan_settings_section.dart';

import '../today/today_test_harness.dart';

void main() {
  late Directory dir;
  late LocalStore store;
  var changes = 0;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_ramadan_settings_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    changes = 0;
  });

  tearDown(() async {
    await sl.reset();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  RamadanSettingsCubit build() => RamadanSettingsCubit(store, onChanged: () => changes++);

  blocTest<RamadanSettingsCubit, RamadanPrefs>(
    'each change is saved and reported once',
    build: build,
    act: (c) async {
      await c.setAdjust(-1);
      await c.setMode(RamadanMode.on);
      await c.setSuhoorReminder(on: false);
      await c.setAdjust(-1); // same value: no emit, no callback
    },
    expect: () => [
      const RamadanPrefs(hijriAdjust: -1),
      const RamadanPrefs(hijriAdjust: -1, mode: RamadanMode.on),
      const RamadanPrefs(hijriAdjust: -1, mode: RamadanMode.on, suhoorReminder: false),
    ],
    verify: (_) {
      expect(changes, 3);
      expect(
        RamadanPrefs.fromStore(store),
        const RamadanPrefs(hijriAdjust: -1, mode: RamadanMode.on, suhoorReminder: false),
      );
    },
  );

  blocTest<RamadanSettingsCubit, RamadanPrefs>(
    'the Quran target cycles 10 -> 20 -> off -> 10',
    build: build,
    act: (c) async {
      await c.cycleQuranTarget();
      await c.cycleQuranTarget();
      await c.cycleQuranTarget();
    },
    expect: () => [
      const RamadanPrefs(quranTarget: 20),
      const RamadanPrefs(quranTarget: 0),
      const RamadanPrefs(),
    ],
  );

  testWidgets('section: hidden without DI; offset sheet updates the preview', (tester) async {
    await tester.pumpWidget(todayApp(const Scaffold(body: RamadanSettingsSection())));
    expect(find.byKey(const ValueKey('row-hijri-adjust')), findsNothing);

    sl.registerFactory<RamadanSettingsCubit>(() => RamadanSettingsCubit(store));
    await tester.pumpWidget(
      todayApp(
        Scaffold(
          body: SingleChildScrollView(child: RamadanSettingsSection(today: DateTime(2027, 2, 8))),
        ),
      ),
    );
    // 2027-02-08 = 1 Ramadan 1448 by the formula.
    expect(find.text('١ رمضان ١٤٤٨'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('row-hijri-adjust')));
    await tester.pumpAndSettle();
    // The save is real Hive IO: let it finish outside the fake clock.
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('hijri-adjust--1')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('اليوم: ٢٩ شعبان ١٤٤٨'), findsOneWidget);
    expect(RamadanPrefs.fromStore(store).hijriAdjust, -1);
  });
}
