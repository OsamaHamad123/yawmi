import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/quran/domain/quran_position_tracker.dart';
import 'package:yawmi/features/quran/domain/quran_progress.dart';
import 'package:yawmi/features/quran/presentation/khatma_cubit.dart';
import 'package:yawmi/features/quran/presentation/khatma_state.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';

import 'quran_test_fakes.dart';

class _MockDays extends Mock implements StatsRepository {}

void main() {
  final today = DateTime(2026, 12, 20);
  late FakeQuranRepository repo;
  late _MockDays days;
  late QuranPositionTracker tracker;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = FakeQuranRepository();
    days = _MockDays();
    tracker = QuranPositionTracker(repo, clock: () => DateTime(2026, 12, 20, 9));
    when(() => days.changes).thenAnswer((_) => const Stream.empty());
    when(() => days.cachedDays(any(), any())).thenReturn([
      DayLog(userId: 'u1', date: DateTime(2026, 12, 19), quranPages: 6),
      DayLog(userId: 'u1', date: today, quranPages: 4),
    ]);
  });

  tearDown(() => repo.dispose());

  KhatmaCubit build() => KhatmaCubit(repo, tracker, days, clock: () => today);

  blocTest<KhatmaCubit, KhatmaState>(
    'not set yet: loaded, no progress, but a pace',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.loaded, isTrue);
      expect(c.state.isSet, isFalse);
      expect(c.state.pace, 5);
      expect(c.state.finishBy, isNull);
      expect(repo.refreshes, 1);
    },
  );

  blocTest<KhatmaCubit, KhatmaState>(
    'setting the page starts the khatma today and forecasts the end',
    build: build,
    act: (c) async {
      await c.load();
      await c.setPage(105);
    },
    verify: (c) {
      final p = c.state.progress!;
      expect(p.currentPage, 105);
      expect(p.khatmaStarted, today);
      expect(c.state.percent, 17); // 104 / 604
      // 500 left at 5/day = 100 days -> today + 99.
      expect(c.state.finishBy, DateTime(2027, 3, 29));
    },
  );

  test('the tracker moves the position and the cubit follows it', () async {
    repo.progress = QuranProgress(userId: 'u1', khatmaStarted: today, currentPage: 600);
    final c = build();
    await c.load();
    await tracker.onPagesRead(7);
    await Future<void>.delayed(Duration.zero);
    expect(c.state.progress!.currentPage, 3);
    expect(c.state.progress!.khatmasDone, 1);
    await c.close();
  });

  test('the tracker ignores pages until a position is set', () async {
    await tracker.onPagesRead(3);
    expect(repo.savedProgress, isEmpty);
  });
}
