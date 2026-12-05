import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_day.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_prefs.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';

DayPrayerTimes _times(DateTime day) {
  DateTime at(int h, int m) => DateTime(day.year, day.month, day.day, h, m);
  return DayPrayerTimes(day, {
    Prayer.fajr: at(4, 58),
    Prayer.dhuhr: at(12, 8),
    Prayer.asr: at(15, 20),
    Prayer.maghrib: at(17, 52),
    Prayer.isha: at(19, 10),
  });
}

void main() {
  final ramadanDay = DateTime(2027, 2, 20); // 13 Ramadan 1448
  final normalDay = DateTime(2026, 12, 10);

  group('RamadanPrefs.isOn', () {
    test('auto follows the Hijri month, with the offset', () {
      const p = RamadanPrefs();
      expect(p.isOn(ramadanDay), isTrue);
      expect(p.isOn(normalDay), isFalse);
      // 2027-02-07 is 29 Shaban by the formula; +1 day = 1 Ramadan.
      expect(p.isOn(DateTime(2027, 2, 7)), isFalse);
      expect(p.copyWith(hijriAdjust: 1).isOn(DateTime(2027, 2, 7)), isTrue);
    });

    test('on / off override the calendar', () {
      expect(const RamadanPrefs(mode: RamadanMode.on).isOn(normalDay), isTrue);
      expect(const RamadanPrefs(mode: RamadanMode.off).isOn(ramadanDay), isFalse);
    });

    test('the offset is clamped to ±2', () {
      expect(const RamadanPrefs().copyWith(hijriAdjust: 5).hijriAdjust, 2);
      expect(const RamadanPrefs().copyWith(hijriAdjust: -9).hijriAdjust, -2);
    });
  });

  group('RamadanRules', () {
    test('dayOf: suhoor = Fajr, iftar = Maghrib, gym 90 min after iftar', () {
      final d = RamadanRules.dayOf(ramadanDay, _times(ramadanDay), const RamadanPrefs())!;
      expect(d.dayOfMonth, 13);
      expect(d.suhoorEnds, DateTime(2027, 2, 20, 4, 58));
      expect(d.iftar, DateTime(2027, 2, 20, 17, 52));
      expect(d.gymFrom, DateTime(2027, 2, 20, 19, 22));
      expect(d.quranTarget, 10);
    });

    test('dayOf is null when off; no day number when forced on', () {
      expect(RamadanRules.dayOf(normalDay, _times(normalDay), const RamadanPrefs()), isNull);
      final forced = RamadanRules.dayOf(
        normalDay,
        _times(normalDay),
        const RamadanPrefs(mode: RamadanMode.on, quranTarget: 20),
      )!;
      expect(forced.dayOfMonth, isNull);
      expect(forced.quranTarget, 20);
    });

    test('targets keep gym days, fix sleep at 23:00, move gym after iftar', () {
      const base = TodayTargets(gymWeekdays: {DateTime.monday}, sleepHour: 1, sleepMinute: 30);
      final t = RamadanRules.targets(base);
      expect(t.gymWeekdays, {DateTime.monday});
      expect((t.sleepHour, t.sleepMinute), (23, 0));
      expect(t.gymAfterMaghrib, const Duration(minutes: 90));
    });
  });

  group('RamadanPrefs storage', () {
    late Directory dir;
    late LocalStore store;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('yawmi_ramadan_prefs_test');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await Hive.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('empty store = defaults; save/load round-trips', () async {
      expect(RamadanPrefs.fromStore(store), RamadanPrefs.defaults);
      const p = RamadanPrefs(
        hijriAdjust: -1,
        mode: RamadanMode.off,
        suhoorReminder: false,
        quranTarget: 20,
      );
      await p.saveTo(store);
      expect(RamadanPrefs.fromStore(store), p);
    });

    test('an unknown stored mode falls back to auto', () async {
      await store.setString(RamadanPrefs.modeKey, 'sometimes');
      expect(RamadanPrefs.fromStore(store).mode, RamadanMode.auto);
    });
  });
}
