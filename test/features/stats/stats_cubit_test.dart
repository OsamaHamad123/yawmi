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

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = _MockRepo();
    when(() => repo.cachedDays(any(), any()))
        .thenReturn([DayLog(userId: 'u', date: today, quranPages: 2)]);
    when(() => repo.refreshDays(any(), any())).thenAnswer(
      (_) async => [DayLog(userId: 'u', date: today, quranPages: 5)],
    );
  });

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
    'setPeriod recomputes for 30 days',
    build: () => StatsCubit(repo, today: () => today),
    act: (c) async {
      await c.load();
      c.setPeriod(30);
    },
    skip: 2,
    expect: () => [
      isA<StatsState>()
          .having((s) => s.period, 'period', 30)
          .having((s) => s.summary!.sleep.length, 'points', 30),
    ],
  );
}
