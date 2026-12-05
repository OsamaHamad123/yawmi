import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_state.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Reviews extends Mock implements ReviewsRepository {}

class _Days extends Mock implements StatsRepository {}

final start = DateTime(2026, 12, 6);
final friday = DateTime(2026, 12, 11);

RoadmapItem item(String id, String area, int period) =>
    RoadmapItem(id: id, areaId: area, kind: RoadmapKind.week, period: period, title: 'بند $id');

void main() {
  late _Profile profile;
  late _Areas areas;
  late _Roadmap roadmap;
  late _Reviews reviews;
  late _Days days;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(WeeklyReview(userId: 'u', weekStart: DateTime(2026)));
  });

  setUp(() {
    profile = _Profile();
    areas = _Areas();
    roadmap = _Roadmap();
    reviews = _Reviews();
    days = _Days();
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    when(areas.cached).thenReturn(const [
      Area(id: 'religion', nameAr: 'الدين', sort: 1, phaseStart: 1),
      Area(id: 'english', nameAr: 'إنجليزي', sort: 6, phaseStart: 2),
    ]);
    when(roadmap.cachedItems).thenReturn([
      item('r1', 'religion', 1),
      item('r2', 'religion', 1),
      item('e1', 'english', 1), // inactive in phase 1: not counted
      item('r3', 'religion', 2),
      item('r4', 'religion', 2),
      item('r5', 'religion', 2),
      item('r6', 'religion', 2),
      item('e2', 'english', 2), // still inactive next week
    ]);
    when(roadmap.cachedProgress).thenReturn({'r1': ItemStatus.done});
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
    when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
    when(() => days.cachedDays(any(), any())).thenReturn([
      DayLog(userId: 'u', date: start, fajr: true, isha: true, quranPages: 2),
      DayLog(userId: 'u', date: DateTime(2026, 12, 8), fajr: true, quranPages: 1, gym: true),
    ]);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => []);
  });

  CheckinCubit build() => CheckinCubit(profile, areas, roadmap, reviews, days, today: () => friday);

  blocTest<CheckinCubit, CheckinState>(
    'load auto-fills the numbers from the week and lists next week\'s active items',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      final s = c.state;
      expect(s.status, CheckinStatus.editing);
      expect(s.week, 1);
      final ci = s.checkin!;
      expect(ci.weekStart, start);
      expect(ci.stats.daysElapsed, 6); // Sun..Fri
      expect(ci.stats.prayersDone, 3);
      expect(ci.stats.quranPages, 3);
      expect(ci.stats.gymSessions, 1);
      expect((ci.itemsDone, ci.itemsTotal), (1, 2));
      expect(s.focusOptions.map((o) => o.title), ['بند r3', 'بند r4', 'بند r5', 'بند r6']);
      expect(s.winSuggestions, isNotEmpty);
      verify(() => days.refreshDays(start, DateTime(2026, 12, 12))).called(1);
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'steps move forward and back; back on step 1 says "leave"',
    build: build,
    act: (c) async {
      await c.load();
      c
        ..next()
        ..next()
        ..next()
        ..next(); // stays on the last step
      expect(c.state.step, 3);
      expect(c.state.isLast, isTrue);
      expect(c.back(), isTrue);
      expect(c.back(), isTrue);
      expect(c.back(), isTrue);
      expect(c.back(), isFalse);
    },
    verify: (c) => expect(c.state.step, 0),
  );

  blocTest<CheckinCubit, CheckinState>(
    'focus picks are capped at 3 and toggle off',
    build: build,
    act: (c) async {
      await c.load();
      for (final t in ['بند r3', 'بند r4', 'بند r5', 'بند r6']) {
        c.toggleFocus(t);
      }
      c.toggleFocus('بند r4');
    },
    verify: (c) => expect(c.state.checkin!.focus, ['بند r3', 'بند r5']),
  );

  blocTest<CheckinCubit, CheckinState>(
    'finish saves a written_by=user review with the answers',
    build: build,
    act: (c) async {
      await c.load();
      c
        ..setWin(0, 'الفجر')
        ..addWin('الفجر') // not duplicated
        ..addWin('خلّصت بند')
        ..toggleObstacleTag('النوم')
        ..setObstacles('سهرت')
        ..toggleFocus('بند r3');
      await c.finish();
    },
    verify: (c) {
      expect(c.state.status, CheckinStatus.saved);
      final saved =
          verify(() => reviews.saveUserReview(captureAny())).captured.single as WeeklyReview;
      expect(saved.writtenBy, 'user');
      expect(saved.userId, 'u');
      expect(saved.weekStart, start);
      expect(saved.wins, 'الفجر\nخلّصت بند');
      expect(saved.summary, contains('اللي عطّلني: النوم، سهرت'));
      expect(saved.nextFocus, '• بند r3');
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    "doesn't overwrite Claude's review of the same week",
    setUp: () =>
        when(() => reviews.cached(any()))
            .thenReturn(WeeklyReview(userId: 'u', weekStart: start, summary: 'من Claude')),
    build: build,
    act: (c) async {
      await c.load();
      await c.finish();
    },
    verify: (c) {
      expect(c.state.claudeReview?.summary, 'من Claude');
      expect(c.state.status, CheckinStatus.saved);
      verifyNever(() => reviews.saveUserReview(any()));
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'a failed save shows an error and can be retried',
    setUp: () => when(() => reviews.saveUserReview(any())).thenThrow(Exception('disk')),
    build: build,
    act: (c) async {
      await c.load();
      await c.finish();
    },
    verify: (c) => expect(c.state.status, CheckinStatus.error),
  );
}
