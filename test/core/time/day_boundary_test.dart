import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/core/time/day_boundary_prefs.dart';
import 'package:yawmi/core/time/day_clock.dart';
import 'package:yawmi/core/time/local_date.dart';
import 'package:yawmi/core/utils/dates.dart';

void main() {
  tearDown(LocalDate.resetBoundaryHour);

  group('logical day with the default 05:00 boundary', () {
    test('going to sleep at 04:30 belongs to yesterday', () {
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 4, 30)), DateTime(2026, 12, 9));
    });

    test('waking at 05:00 is today', () {
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 5)), DateTime(2026, 12, 10));
    });
  });

  group('user-set boundary', () {
    test('03:00: sleeping at 03:30 is already the new day', () {
      LocalDate.boundaryHour = 3;
      expect(Dates.logicalDayStartHour, 3);
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 2, 59)), DateTime(2026, 12, 9));
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 3, 30)), DateTime(2026, 12, 10));
    });

    test('06:00: sleeping at 05:30 still counts for last night', () {
      LocalDate.boundaryHour = 6;
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 5, 30)), DateTime(2026, 12, 9));
      expect(Dates.logicalDate(DateTime(2026, 12, 10, 6)), DateTime(2026, 12, 10));
      // Across a month / year edge too.
      expect(Dates.logicalDate(DateTime(2027, 1, 1, 5, 59)), DateTime(2026, 12, 31));
    });

    test('is clamped to 03:00..06:00', () {
      LocalDate.boundaryHour = 0;
      expect(LocalDate.boundaryHour, 3);
      LocalDate.boundaryHour = 9;
      expect(LocalDate.boundaryHour, 6);
    });

    test('an explicit boundaryHour still wins', () {
      LocalDate.boundaryHour = 6;
      expect(
        LocalDate.logical(DateTime(2026, 12, 10, 5), boundaryHour: 5),
        LocalDate(2026, 12, 10),
      );
    });

    test('DayClock follows the setting unless given its own hour', () {
      LocalDate.boundaryHour = 4;
      final now = DateTime(2026, 12, 10, 4, 30);
      final follows = DayClock(clock: FunctionClock(() => now), listenToLifecycle: false);
      final fixed = DayClock(
        clock: FunctionClock(() => now),
        boundaryHour: 5,
        listenToLifecycle: false,
      );
      expect(follows.boundaryHour, 4);
      expect(follows.current.logical, LocalDate(2026, 12, 10));
      expect(fixed.current.logical, LocalDate(2026, 12, 9));
      follows.dispose();
      fixed.dispose();
    });
  });

  group('DayBoundaryPrefs', () {
    late Directory dir;
    late LocalStore store;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('yawmi_boundary_test');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('defaults to 05:00, saves, and applies on the next start', () async {
      expect(DayBoundaryPrefs.read(store), 5);
      await DayBoundaryPrefs.save(store, 4);
      expect(LocalDate.boundaryHour, 4);
      LocalDate.resetBoundaryHour();
      DayBoundaryPrefs.apply(store); // what main / BackgroundStore do
      expect(LocalDate.boundaryHour, 4);
    });

    test('a corrupt value is clamped', () async {
      await store.setInt(DayBoundaryPrefs.key, 12);
      expect(DayBoundaryPrefs.read(store), 6);
    });
  });
}
