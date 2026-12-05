import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/notifications/data/anti_nag_store.dart';
import 'package:yawmi/features/notifications/domain/anti_nag.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/notifications/presentation/anti_nag_cubit.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/day_ritual.dart';

class _MockScheduler extends Mock implements NotificationScheduler {}

class _MockDays extends Mock implements DayRepository {}

void main() {
  const prefs = NotificationPrefs.defaults;

  group('AntiNag rules', () {
    test('an app open answers the reminder whose window it falls in', () {
      final d10 = DateTime(2026, 12, 10);
      expect(AntiNag.answeredBy(NagKind.morning, DateTime(2026, 12, 10, 8), prefs), d10);
      expect(AntiNag.answeredBy(NagKind.morning, DateTime(2026, 12, 10, 7), prefs), isNull);
      expect(AntiNag.answeredBy(NagKind.morning, DateTime(2026, 12, 10, 12), prefs), isNull);
      // 00:30 still answers last night's 21:30 nudge.
      expect(AntiNag.answeredBy(NagKind.evening, DateTime(2026, 12, 11, 0, 30), prefs), d10);
      expect(AntiNag.answeredBy(NagKind.windDown, DateTime(2026, 12, 10, 23), prefs), d10);
    });

    int streak(DateTime now, {Set<String> answered = const {}, String since = '2026-12-01'}) =>
        AntiNag.ignoredStreak(
          kind: NagKind.morning,
          record: NagRecord(answered: answered, since: since),
          now: now,
          prefs: prefs,
        );

    test('counts closed windows backwards until an answered day, capped at 5', () {
      // 13:00 on the 10th: the 10th's window (till 12:00) is closed.
      final now = DateTime(2026, 12, 10, 13);
      expect(streak(now), 5);
      expect(streak(now, answered: {'2026-12-08'}), 2); // 10th, 9th
      expect(streak(now, answered: {'2026-12-10'}), 0);
      // 09:00: today's window still open, judged from yesterday.
      expect(streak(DateTime(2026, 12, 10, 9), answered: {'2026-12-07'}), 2);
    });

    test('days before "since" never count', () {
      expect(streak(DateTime(2026, 12, 10, 13), since: '2026-12-08'), 3);
      expect(streak(DateTime(2026, 12, 10, 13), since: '2026-12-11'), 0);
    });

    test('doing the thing anyway counts as answered', () {
      final n = AntiNag.ignoredStreak(
        kind: NagKind.windDown,
        record: const NagRecord(since: '2026-12-01'),
        now: DateTime(2026, 12, 10, 13),
        prefs: prefs,
        doneAnyway: (d) => d.day == 7,
      );
      expect(n, 2); // the 9th and the 8th (the 10th's window isn't over)
    });
  });

  group('AntiNagCubit', () {
    late Directory dir;
    late LocalStore store;
    late _MockScheduler scheduler;
    late _MockDays days;
    late DateTime now;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('yawmi_anti_nag_test');
      store = LocalStore();
      await store.initForTest(dir.path);
      scheduler = _MockScheduler();
      when(scheduler.rescheduleAll).thenAnswer((_) async {});
      days = _MockDays();
      registerFallbackValue(DateTime(2026));
      when(() => days.cachedDay(any()))
          .thenAnswer((i) => DayLog.empty('u', i.positionalArguments.first as DateTime));
      now = DateTime(2026, 12, 10, 14);
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await Hive.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    AntiNagCubit build() => AntiNagCubit(
      store: store,
      nags: AntiNagStore(store),
      scheduler: scheduler,
      days: days,
      shutdown: InMemoryShutdownLog(),
      clock: () => now,
    );

    Future<void> startedOn(String since) async {
      for (final k in NagKind.values) {
        await AntiNagStore(store).restartFrom(k, DateTime.parse(since));
      }
    }

    blocTest<AntiNagCubit, AntiNagState>(
      'a fresh install never prompts (nothing to hold against it yet)',
      build: build,
      act: (c) => c.check(),
      expect: () => [const AntiNagState()],
    );

    blocTest<AntiNagCubit, AntiNagState>(
      '5 ignored mornings in a row → "نخففه؟" for the morning brief',
      setUp: () => startedOn('2026-12-01'),
      build: build,
      act: (c) => c.check(),
      expect: () => [const AntiNagState(kind: NagKind.morning, days: 5)],
    );

    blocTest<AntiNagCubit, AntiNagState>(
      'opening the app in the window answers it',
      setUp: () async {
        await startedOn('2026-12-01');
        // Opened every morning, every night after 21:30, every wind-down.
        for (var d = 1; d <= 10; d++) {
          for (final k in NagKind.values) {
            await AntiNagStore(store).markAnswered(k, DateTime(2026, 12, d));
          }
        }
      },
      build: build,
      act: (c) => c.check(),
      expect: () => [const AntiNagState()],
    );

    blocTest<AntiNagCubit, AntiNagState>(
      '"طفّيه" switches the reminder off and reschedules',
      setUp: () => startedOn('2026-12-01'),
      build: build,
      act: (c) async {
        await c.check();
        await c.turnOff();
      },
      expect: () => [const AntiNagState(kind: NagKind.morning, days: 5), const AntiNagState()],
      verify: (_) {
        expect(NotificationPrefs.fromStore(store).morning, isFalse);
        verify(scheduler.rescheduleAll).called(1);
      },
    );

    blocTest<AntiNagCubit, AntiNagState>(
      '"خليه" keeps it and starts a fresh count',
      setUp: () async {
        await startedOn('2026-12-01');
        // Only the morning is ignored.
        for (var d = 1; d <= 10; d++) {
          await AntiNagStore(store).markAnswered(NagKind.evening, DateTime(2026, 12, d));
          await AntiNagStore(store).markAnswered(NagKind.windDown, DateTime(2026, 12, d));
        }
      },
      build: build,
      act: (c) async {
        await c.check();
        await c.keep();
        await c.check();
      },
      expect: () => [const AntiNagState(kind: NagKind.morning, days: 5), const AntiNagState()],
      verify: (_) => expect(NotificationPrefs.fromStore(store).morning, isTrue),
    );
  });
}
