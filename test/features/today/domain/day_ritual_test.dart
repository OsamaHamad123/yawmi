import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/today/data/local_shutdown_log.dart';
import 'package:yawmi/features/today/domain/day_ritual.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';

import 'fixed_times.dart';

void main() {
  group('DayRitual', () {
    test('shutdown time: from 20:00 (or Isha if later) until 05:00', () {
      final isha = DateTime(2026, 12, 10, 18, 30);
      expect(DayRitual.isShutdownTime(DateTime(2026, 12, 10, 19, 59), isha), isFalse);
      expect(DayRitual.isShutdownTime(DateTime(2026, 12, 10, 20), isha), isTrue);
      expect(DayRitual.isShutdownTime(DateTime(2026, 12, 11, 1), isha), isTrue);
      expect(DayRitual.isShutdownTime(DateTime(2026, 12, 11, 5), isha), isFalse);
      // Summer: Isha 21:05 comes first.
      final late = DateTime(2026, 6, 10, 21, 5);
      expect(DayRitual.isShutdownTime(DateTime(2026, 6, 10, 20, 30), late), isFalse);
      expect(DayRitual.isShutdownTime(DateTime(2026, 6, 10, 21, 10), late), isTrue);
    });

    test('cleanTask: one trimmed line, capped, empty = null', () {
      expect(DayRitual.cleanTask('  ship\n the  API '), 'ship the API');
      expect(DayRitual.cleanTask('   '), isNull);
      expect(DayRitual.cleanTask(null), isNull);
      expect(DayRitual.cleanTask('x' * 300)!.length, DayLog.mainTaskMaxLength);
    });

    test('a different main task starts undone; the same one keeps its tick', () {
      final d = DayLog.empty(
        'u',
        DateTime(2026, 12, 10),
      ).copyWith(mainTask: 'A', mainTaskDone: true);
      expect(DayRitual.withMainTask(d, 'A').mainTaskDone, isTrue);
      expect(DayRitual.withMainTask(d, 'B').mainTaskDone, isFalse);
      expect(DayRitual.withMainTask(d, null).mainTask, isNull);
    });

    test('energy is clamped to 1..5', () {
      expect(DayRitual.clampEnergy(0), 1);
      expect(DayRitual.clampEnergy(9), 5);
      expect(DayRitual.clampEnergy(null), isNull);
    });

    test("done when logged here, or when tomorrow's task already exists", () {
      final tomorrow = DayLog.empty('u', DateTime(2026, 12, 11));
      expect(DayRitual.shutdownDone(logged: false, tomorrow: tomorrow), isFalse);
      expect(DayRitual.shutdownDone(logged: true, tomorrow: tomorrow), isTrue);
      expect(
        DayRitual.shutdownDone(logged: false, tomorrow: tomorrow.copyWith(mainTask: 'x')),
        isTrue,
      );
    });
  });

  group('NowRules shutdown card', () {
    NowSuggestion suggest(DateTime now, {bool shutdownDone = false, bool sleep = false}) {
      final today = times(now);
      final tomorrowFajr = times(DateTime(now.year, now.month, now.day + 1))[Prayer.fajr];
      return NowRules.suggest(
        NowInputs(
          now: now,
          current: PrayerTiming.current(
            now: now,
            yesterday: times(DateTime(now.year, now.month, now.day - 1)),
            today: today,
            tomorrowFajr: tomorrowFajr,
          ),
          currentLogged: true,
          todayTimes: today,
          tomorrowFajr: tomorrowFajr,
          wakeLogged: true,
          sleepLogged: sleep,
          gymLogged: true,
          liveStatuses: const {},
          shutdownDone: shutdownDone,
          mainTask: 'API',
        ),
      );
    }

    test('shows in the evening before wind-down, with the main task', () {
      expect(suggest(DateTime(2026, 12, 10, 19)), isA<NowIdle>());
      expect(suggest(DateTime(2026, 12, 10, 20, 15)), const NowShutdown(mainTask: 'API'));
      expect(suggest(DateTime(2026, 12, 10, 22, 30)), const NowShutdown(mainTask: 'API'));
    });

    test('gone once done or once asleep', () {
      expect(suggest(DateTime(2026, 12, 10, 22, 30), shutdownDone: true), isA<NowWindDown>());
      expect(suggest(DateTime(2026, 12, 10, 22, 30), sleep: true), isA<NowIdle>());
    });
  });

  group('LocalShutdownLog', () {
    late Directory dir;
    late LocalStore store;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('yawmi_shutdown_test');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await Hive.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('keeps the newest date; earlier dates count as done', () async {
      final log = LocalShutdownLog(store);
      expect(log.isDone(DateTime(2026, 12, 10)), isFalse);
      await log.markDone(DateTime(2026, 12, 10));
      await log.markDone(DateTime(2026, 12, 8)); // never moves back
      expect(log.isDone(DateTime(2026, 12, 9)), isTrue);
      expect(log.isDone(DateTime(2026, 12, 10)), isTrue);
      expect(log.isDone(DateTime(2026, 12, 11)), isFalse);
    });
  });
}
