import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/focus/domain/focus_session.dart';
import 'package:yawmi/features/focus/presentation/focus_cubit.dart';
import 'package:yawmi/features/focus/presentation/focus_state.dart';

import 'focus_test_fakes.dart';

void main() {
  late FocusFixture f;

  setUp(() => f = FocusFixture());

  group('setup', () {
    blocTest<FocusCubit, FocusState>(
      'load picks this week\'s length and target from the ramp',
      setUp: () => f.week = 3,
      build: () => f.build(),
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.loaded, isTrue);
        expect(c.state.phase, FocusPhase.setup);
        expect(c.state.minutes, 30);
        expect(c.state.weekMinutes, 30);
        expect(c.state.sessionsTarget, 2);
      },
    );

    blocTest<FocusCubit, FocusState>(
      'length is editable and clamped',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        c
          ..setMinutes(35)
          ..setGoal('auth screen')
          ..setMinutes(1000);
      },
      verify: (c) {
        expect(c.state.minutes, 120);
        expect(c.state.goal, 'auth screen');
      },
    );
  });

  group('session', () {
    blocTest<FocusCubit, FocusState>(
      'start persists, notifies and counts down',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        c.setGoal('  login flow ');
        await c.start();
        f.advance(const Duration(minutes: 20));
        await c.tick();
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.running);
        expect(c.state.goal, 'login flow');
        expect(c.state.remaining, const Duration(minutes: 30));
        expect(f.store.load()!.isRunning, isTrue);
        expect(f.notifier.calls, ['running']);
        expect(f.tickers, 1);
      },
    );

    blocTest<FocusCubit, FocusState>(
      'completes once at the end time and counts it on Today',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.start();
        f.advance(const Duration(minutes: 50));
        await c.tick();
        await c.tick(); // more ticks never count it twice
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.done);
        expect(c.state.sessionsToday, 1);
        expect(f.sessionsOn(DateTime(2027, 1, 4)), 1);
        expect(f.store.load(), isNull, reason: 'forgotten once counted');
        expect(f.notifier.calls.last, 'done');
      },
    );

    blocTest<FocusCubit, FocusState>(
      'pause freezes the remaining time',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.start();
        f.advance(const Duration(minutes: 10));
        await c.pause();
        f.advance(const Duration(hours: 1));
        await c.tick(); // paused: nothing happens
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.paused);
        expect(c.state.remaining, const Duration(minutes: 40));
        expect(f.notifier.calls, ['running', 'paused']);
        expect(f.sessions, isEmpty);
      },
    );

    blocTest<FocusCubit, FocusState>(
      'resume moves the end time by the paused duration',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.start();
        f.advance(const Duration(minutes: 10));
        await c.pause();
        f.advance(const Duration(hours: 1));
        await c.resume();
        f.advance(const Duration(minutes: 39));
        await c.tick();
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.running);
        expect(c.state.remaining, const Duration(minutes: 1));
        expect(c.state.session!.endsAt, DateTime(2027, 1, 4, 10, 50));
      },
    );

    blocTest<FocusCubit, FocusState>(
      'stop abandons without counting and keeps the goal for the retry',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        c.setGoal('tests');
        await c.start();
        f.advance(const Duration(minutes: 49));
        await c.stop();
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.setup);
        expect(c.state.goal, 'tests');
        expect(f.sessions, isEmpty);
        expect(f.store.load(), isNull);
        expect(f.notifier.calls.last, 'clear');
      },
    );

    blocTest<FocusCubit, FocusState>(
      'a session started at 00:30 counts on last night (logical day)',
      setUp: () => f.now = DateTime(2027, 1, 5, 0, 30),
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.start();
        f.advance(const Duration(minutes: 50));
        await c.tick();
      },
      verify: (_) => expect(f.sessionsOn(DateTime(2027, 1, 4)), 1),
    );
  });

  group('restore after the app is killed', () {
    test(
      'a still-running session resumes with the right remaining time',
      () async {
        final first = f.build();
        await first.load();
        await first.start();
        await first.close(); // killed

        f.advance(const Duration(minutes: 12));
        final second = f.build();
        await second.load();
        expect(second.state.phase, FocusPhase.running);
        expect(second.state.remaining, const Duration(minutes: 38));
        expect(
          f.notifier.calls.last,
          'running',
          reason: 'notification shown again',
        );
        await second.close();
      },
    );

    test('a session that ended while dead is counted once, silently', () async {
      final first = f.build();
      await first.load();
      await first.start();
      await first.close();

      f.advance(const Duration(hours: 3));
      final second = f.build();
      await second.load();
      expect(
        second.state.phase,
        FocusPhase.setup,
        reason: 'no stale done screen',
      );
      expect(second.state.sessionsToday, 1);
      expect(f.sessions.values.single, 1);
      expect(f.notifier.calls.last, 'clear');
      expect(f.store.load(), isNull);

      // Loading again (opening the page) never counts it again.
      await second.load();
      final third = f.build();
      await third.load();
      expect(f.sessions.values.single, 1);
      await second.close();
      await third.close();
    });

    test('ended just now: the done screen is shown', () async {
      final first = f.build();
      await first.load();
      await first.start();
      await first.close();

      f.advance(const Duration(minutes: 51));
      final second = f.build();
      await second.load();
      expect(second.state.phase, FocusPhase.done);
      expect(f.notifier.calls.last, 'done');
      await second.close();
    });

    test(
      'killed between "completed" and the count: counted on restore',
      () async {
        final session = FocusSession.start(
          now: f.now,
          minutes: 50,
          goal: '',
        ).complete();
        await f.store.save(session);
        final c = f.build();
        await c.load();
        expect(f.sessions.values.single, 1);
        expect(f.store.load(), isNull);
        await c.close();
      },
    );

    test('a paused session stays paused', () async {
      final first = f.build();
      await first.load();
      await first.start();
      f.advance(const Duration(minutes: 5));
      await first.pause();
      await first.close();

      f.advance(const Duration(days: 1));
      final second = f.build();
      await second.load();
      expect(second.state.phase, FocusPhase.paused);
      expect(second.state.remaining, const Duration(minutes: 45));
      await second.close();
    });

    test('a corrupt record is ignored', () async {
      f.store.raw = '{"status":"running"}';
      final c = f.build();
      await c.load();
      expect(c.state.phase, FocusPhase.setup);
      await c.close();
    });
  });

  group('distraction notepad', () {
    blocTest<FocusCubit, FocusState>(
      'lines are appended during a session and survive it until cleared',
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.start();
        await c.addDistraction('  reply to client ');
        await c.addDistraction('   ');
        await c.addDistraction('check bank');
        f.advance(const Duration(minutes: 50));
        await c.tick();
        c.newSession();
      },
      verify: (c) {
        expect(c.state.phase, FocusPhase.setup);
        expect(c.state.distractions, ['reply to client', 'check bank']);
      },
    );

    blocTest<FocusCubit, FocusState>(
      'clear empties the list',
      setUp: () => f.store.lines.addAll(['a', 'b']),
      build: () => f.build(),
      act: (c) async {
        await c.load();
        await c.clearDistractions();
      },
      verify: (c) {
        expect(c.state.distractions, isEmpty);
        expect(f.store.lines, isEmpty);
      },
    );
  });

  test('session JSON round-trips (what the Hive box stores)', () {
    final s = FocusSession.start(
      now: DateTime(2027, 1, 4, 9),
      minutes: 50,
      goal: 'x',
    ).pause(DateTime(2027, 1, 4, 9, 10));
    expect(FocusSession.fromJson(s.toJson()), s);
  });
}
