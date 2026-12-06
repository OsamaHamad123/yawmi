import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/today/domain/day_ritual.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/presentation/ritual/ritual_cubit.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_state.dart';

import 'domain/fixed_times.dart';
import 'today_test_harness.dart';

class _MockNotifications extends Mock implements NotificationScheduler {}

void main() {
  setUpAll(TodayFixture.registerFallbacks);

  final dec10 = DateTime(2026, 12, 10);
  final dec11 = DateTime(2026, 12, 11);

  group('TodayCubit day ritual', () {
    late TodayFixture f;
    late _MockNotifications notifications;
    late InMemoryShutdownLog shutdown;

    TodayCubit build() => TodayCubit(
      days: f.days,
      expenses: f.expenses,
      profile: f.profile,
      areas: f.areas,
      prayers: FixedPrayerTimes(),
      notifications: notifications,
      clock: () => f.now,
      shutdown: shutdown,
      mainTaskIdeas: (d) => ['week item', 'free task'],
    );

    setUp(() {
      // 21:00 on Thursday: past Isha (18:30) and 20:00, every prayer logged.
      f = TodayFixture(now: DateTime(2026, 12, 10, 21));
      f.put(
        DayLog.empty('u', dec10).copyWith(
          fajr: true,
          dhuhr: true,
          asr: true,
          maghrib: true,
          isha: true,
          gym: true,
          mainTask: 'API',
        ),
      );
      notifications = _MockNotifications();
      when(notifications.rescheduleAll).thenAnswer((_) async {});
      when(() => notifications.onDayLogged(any())).thenAnswer((_) async {});
      shutdown = InMemoryShutdownLog();
    });

    blocTest<TodayCubit, TodayState>(
      'the evening card offers the shutdown with today\'s main task',
      build: build,
      act: (c) => c.load(),
      verify: (c) => expect(c.state.suggestion, const NowShutdown(mainTask: 'API')),
    );

    blocTest<TodayCubit, TodayState>(
      'completing it writes today + tomorrow, hides the card, rebuilds notifications',
      build: build,
      act: (c) async {
        await c.load();
        await c.completeShutdown(
          const ShutdownAnswers(todayDone: true, tomorrowTask: 'Write tests', energy: 4),
        );
      },
      verify: (c) {
        final today = f.days.cachedDay(dec10);
        expect(today.mainTaskDone, isTrue);
        expect(today.energy, 4);
        expect(f.days.cachedDay(dec11).mainTask, 'Write tests');
        expect(shutdown.isDone(dec10), isTrue);
        expect(c.state.suggestion, isNot(isA<NowShutdown>()));
        expect(c.state.day.mainTaskDone, isTrue);
        verify(notifications.rescheduleAll).called(1);
      },
    );

    blocTest<TodayCubit, TodayState>(
      '"مش الليلة" hides the card without writing anything',
      build: build,
      act: (c) async {
        await c.load();
        await c.skipShutdown();
      },
      verify: (c) {
        expect(c.state.suggestion, isA<NowIdle>()); // 21:00: before wind-down
        expect(f.days.cachedDay(dec11).mainTask, isNull);
      },
    );

    blocTest<TodayCubit, TodayState>(
      'main task, done tick, energy and note on the date on screen',
      build: build,
      act: (c) async {
        await c.load();
        await c.setMainTask('  Ship   v2.1 ');
        await c.setMainTaskDone(done: true);
        await c.setEnergy(7);
        await c.setNote('  tired but ok ');
      },
      verify: (c) {
        final d = c.state.day;
        expect(d.mainTask, 'Ship v2.1');
        expect(d.mainTaskDone, isTrue);
        expect(d.energy, 5);
        expect(d.note, 'tired but ok');
      },
    );

    blocTest<TodayCubit, TodayState>(
      'a new main task text starts undone; clearing the note stores null',
      build: build,
      act: (c) async {
        await c.load();
        await c.setMainTaskDone(done: true);
        await c.setMainTask('Something else');
        await c.setNote('x');
        await c.setNote('   ');
      },
      verify: (c) {
        expect(c.state.day.mainTaskDone, isFalse);
        expect(c.state.day.note, isNull);
      },
    );

    test('ideas come from the injected source', () {
      expect(build().mainTaskIdeas(dec11), ['week item', 'free task']);
    });
  });

  group('RitualCubit', () {
    ShutdownAnswers? saved;
    Future<void> onFinish(ShutdownAnswers a) async => saved = a;

    setUp(() => saved = null);

    test('steps: the "done?" step only exists when today has a main task', () {
      expect(RitualCubit(onFinish: onFinish).state.steps, [RitualStep.tomorrow, RitualStep.energy]);
      expect(RitualCubit(onFinish: onFinish, todayTask: 'API').state.steps, RitualStep.values);
    });

    blocTest<RitualCubit, RitualState>(
      'answering today moves on; an idea fills tomorrow; energy toggles',
      build: () => RitualCubit(onFinish: onFinish, todayTask: 'API', ideas: const ['A', 'B']),
      act: (c) {
        c
          ..answerToday(done: false)
          ..pickIdea('B')
          ..next()
          ..setEnergy(3)
          ..setEnergy(3);
      },
      verify: (c) {
        expect(c.state.todayDone, isFalse);
        expect(c.state.tomorrowTask, 'B');
        expect(c.state.step, RitualStep.energy);
        expect(c.state.energy, isNull);
      },
    );

    blocTest<RitualCubit, RitualState>(
      'finish saves cleaned answers once',
      build: () => RitualCubit(onFinish: onFinish, tomorrowTask: 'old', ideas: const ['old', 'A']),
      act: (c) async {
        c
          ..setTomorrow('  new  task ')
          ..next()
          ..setEnergy(2);
        await c.finish();
        await c.finish();
      },
      verify: (c) {
        expect(saved, const ShutdownAnswers(tomorrowTask: 'new task', energy: 2));
        expect(c.state.finished, isTrue);
        // The already-written task isn't offered again as an idea.
        expect(c.state.ideas, ['A']);
      },
    );

    blocTest<RitualCubit, RitualState>(
      'back never goes before the first step',
      build: () => RitualCubit(onFinish: onFinish),
      act: (c) => c
        ..back()
        ..next()
        ..next()
        ..next(),
      verify: (c) => expect(c.state.step, RitualStep.energy),
    );
    test('a time goes with the task; picking it again clears it', () {
      final c = RitualCubit(onFinish: onFinish)
        ..setSlot(MainTaskSlot.afterAsr)
        ..setTomorrow('Send the proposal');
      expect(c.answers.tomorrowSlot, MainTaskSlot.afterAsr);
      c.setSlot(MainTaskSlot.afterAsr);
      expect(c.answers.tomorrowSlot, isNull);
      // No task: no reminder time either.
      final empty = RitualCubit(onFinish: onFinish)..setSlot(MainTaskSlot.morning);
      expect(empty.answers.tomorrowSlot, isNull);
    });
  });
}
