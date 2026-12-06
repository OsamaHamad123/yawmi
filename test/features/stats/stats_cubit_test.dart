import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/stats/presentation/stats_cubit.dart';
import 'package:yawmi/features/stats/presentation/stats_state.dart';

class _MockRepo extends Mock implements StatsRepository {}

void main() {
  final today = DateTime(2026, 12, 10);
  late _MockRepo repo;
  late StreamController<void> changes;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = _MockRepo();
    changes = StreamController<void>.broadcast();
    when(() => repo.changes).thenAnswer((_) => changes.stream);
    when(() => repo.cachedDays(any(), any()))
        .thenReturn([DayLog(userId: 'u', date: today, quranPages: 2)]);
    when(() => repo.refreshDays(any(), any()))
        .thenAnswer((_) async => [DayLog(userId: 'u', date: today, quranPages: 5)]);
  });

  tearDown(() => changes.close());

  blocTest<StatsCubit, StatsState>(
    'load emits cache first, then refreshed data',
    build: () => StatsCubit(repo, today: () => today),
    act: (c) => c.load(),
    expect: () => [
      isA<StatsState>().having((s) => s.summary!.quranTotal, 'cache', 2),
      isA<StatsState>().having((s) => s.summary!.quranTotal, 'fresh', 5),
    ],
  );

  blocTest<StatsCubit, StatsState>(
    'setPeriod recomputes; days before the first log are not counted',
    build: () => StatsCubit(repo, today: () => today),
    act: (c) async {
      await c.load();
      c.setPeriod(30);
    },
    skip: 2,
    expect: () => [
      isA<StatsState>()
          .having((s) => s.period, 'period', 30)
          // Only today was ever logged: a 1-day view, not "1 of 30".
          .having((s) => s.summary!.days, 'days', 1),
    ],
  );

  blocTest<StatsCubit, StatsState>(
    'habit strengths: only habits done at least once, gym counted per week',
    setUp: () {
      final days = [
        DayLog(userId: 'u', date: DateTime(2026, 12, 7), quranPages: 1, gym: true),
        DayLog(userId: 'u', date: DateTime(2026, 12, 8), quranPages: 1),
        DayLog(userId: 'u', date: DateTime(2026, 12, 9), englishMinutes: 10),
        DayLog(userId: 'u', date: today, quranPages: 3, gym: true),
      ];
      when(() => repo.cachedDays(any(), any())).thenReturn(days);
      when(() => repo.refreshDays(any(), any())).thenAnswer((_) async => days);
    },
    build: () => StatsCubit(repo, today: () => today),
    act: (c) => c.load(),
    verify: (c) {
      final h = c.state.habits;
      expect(h.keys, unorderedEquals([StatsHabit.quran, StatsHabit.english]));
      // Quran: done, done, missed, done (today) → one gap forgiven.
      expect(h[StatsHabit.quran]!.chain, 3);
      expect(h[StatsHabit.quran]!.missedLastDay, isFalse);
      // Dec 6 2026 is a Sunday: two gym days this week.
      expect(c.state.gymThisWeek, 2);
    },
  );

  blocTest<StatsCubit, StatsState>(
    'a days change elsewhere (prayer logged on Today) reloads from cache, debounced',
    build: () =>
        StatsCubit(repo, today: () => today, refreshDebounce: const Duration(milliseconds: 20)),
    act: (c) async {
      await c.load();
      c.setPeriod(30);
      when(() => repo.cachedDays(any(), any()))
          .thenReturn([DayLog(userId: 'u', date: today, quranPages: 9)]);
      changes
        ..add(null)
        ..add(null)
        ..add(null);
    },
    wait: const Duration(milliseconds: 60),
    skip: 3, // cache, refresh, period 30
    expect: () => [
      isA<StatsState>()
          .having((s) => s.status, 'no spinner', StatsStatus.ready)
          .having((s) => s.period, 'period kept', 30)
          .having((s) => s.summary!.quranTotal, 'reloaded', 9),
    ],
    verify: (_) => verify(() => repo.refreshDays(any(), any())).called(1),
  );
}
