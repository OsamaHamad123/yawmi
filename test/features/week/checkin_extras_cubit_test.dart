import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_state.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

import '../weekly_log/fake_weekly_log_repository.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Reviews extends Mock implements ReviewsRepository {}

class _Days extends Mock implements StatsRepository {}

final start = DateTime(2026, 12, 6);

/// Week 4 (Sun 27 Dec): its Friday is 1 Jan 2027, the first of the month.
final bodyWeek = DateTime(2026, 12, 27);
final bodyFriday = DateTime(2027);

void main() {
  late _Profile profile;
  late _Areas areas;
  late _Roadmap roadmap;
  late _Reviews reviews;
  late _Days days;
  late FakeWeeklyLogRepository log;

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
    log = FakeWeeklyLogRepository();
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    when(areas.cached).thenReturn(const [
      Area(id: 'religion', nameAr: 'الدين', sort: 1, phaseStart: 1),
      Area(id: 'business', nameAr: 'البزنس', sort: 5, phaseStart: 1),
      Area(id: 'english', nameAr: 'إنجليزي', sort: 6, phaseStart: 2),
      Area(id: 'content', nameAr: 'المحتوى', sort: 10, phaseStart: 1),
    ]);
    when(roadmap.cachedItems).thenReturn(const []);
    when(roadmap.cachedProgress).thenReturn({});
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
    when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
    when(() => days.cachedDays(any(), any())).thenReturn(const []);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => []);
  });

  tearDown(() => log.dispose());

  CheckinCubit build(DateTime today) =>
      CheckinCubit(profile, areas, roadmap, reviews, days, log: log, today: () => today);

  blocTest<CheckinCubit, CheckinState>(
    'a first-Friday week adds counters (active areas only) and the body step',
    build: () => build(bodyFriday),
    act: (c) => c.load(),
    verify: (c) {
      final s = c.state;
      // Every step except the H6 carry-over (no tasks repository here).
      expect(s.stepKinds, CheckinStep.values.where((k) => k != CheckinStep.carryOver));
      expect(s.counterAreas.map((a) => a.id), ['business', 'content']); // english: phase 2
      expect(s.bodyMonth, DateTime(2027));
      expect(log.refreshes, 1);
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'a mid-month week has counters but no body step',
    build: () => build(DateTime(2026, 12, 11)),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.stepKinds, isNot(contains(CheckinStep.body)));
      expect(c.state.stepKinds, contains(CheckinStep.counters));
      expect(c.state.stepCount, 5);
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'optional steps read "skip" until something is typed',
    build: () => build(bodyFriday),
    act: (c) async {
      await c.load();
      c.next(); // wins: never skippable
      expect(c.state.canSkip, isFalse);
      c.next();
      expect(c.state.current, CheckinStep.counters);
      expect(c.state.canSkip, isTrue);
      c.setCounter('business', 'offers', '٣');
      expect(c.state.canSkip, isFalse);
      c.next();
      expect(c.state.current, CheckinStep.body);
      expect(c.state.canSkip, isTrue);
      c.toggleEnergy(7);
      expect(c.state.canSkip, isFalse);
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'finish saves 3 wins, touched areas only, and the month\'s body row',
    build: () => build(bodyFriday),
    act: (c) async {
      await c.load();
      c
        ..setWin(0, 'بعت أول عرض')
        ..addWin('بعت أول عرض') // already there
        ..setWin(2, 'صحيت للفجر')
        ..setCounter('business', 'offers', '3')
        ..setCounter('business', 'collected_usd', '120.5')
        ..setCounter('business', 'replies', 'abc') // not a number: unanswered
        ..setCounterNote('business', 'الفيديو بالعرض جاب رد')
        ..setWeight('82.46')
        ..setWaist('9') // out of range: unanswered
        ..toggleEnergy(6)
        ..toggleEnergy(8);
      await c.finish();
    },
    verify: (c) {
      expect(c.state.status, CheckinStatus.saved);
      expect(log.wins.map((w) => (w.text, w.sort)), [('بعت أول عرض', 1), ('صحيت للفجر', 2)]);
      expect(log.counters.keys, ['2026-12-27|business']); // content untouched: no row
      final b = log.counters.values.single;
      expect(b.counts, {'offers': 3, 'collected_usd': 120.5});
      expect(b.note, 'الفيديو بالعرض جاب رد');
      final body = log.body['2027-01-01']!;
      expect((body.weightKg, body.waistCm, body.energy), (82.5, null, 8));
      final review =
          verify(() => reviews.saveUserReview(captureAny())).captured.single as WeeklyReview;
      expect(review.wins, 'بعت أول عرض\nصحيت للفجر');
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    're-opening prefills what was saved; clearing a win removes it',
    setUp: () {
      log
        ..wins.add(
          WinEntry(
            id: 'a',
            userId: 'u',
            weekStart: bodyWeek,
            text: 'قديم',
            createdAt: DateTime.utc(2026),
          ),
        )
        ..counters['2026-12-27|content'] = AreaCounterEntry(
          userId: 'u',
          weekStart: bodyWeek,
          areaId: 'content',
          counts: const {'videos': 2},
        )
        ..body['2027-01-01'] = BodyCheckin(userId: 'u', month: DateTime(2027), weightKg: 83);
    },
    build: () => build(bodyFriday),
    act: (c) async {
      await c.load();
      expect(c.state.checkin!.wins, ['قديم', '', '']);
      expect(c.state.extras.counter('content', 'videos'), 2);
      expect(c.state.extras.weightKg, 83);
      c
        ..setWin(0, '')
        ..setCounter('content', 'videos', '');
      await c.finish();
    },
    verify: (c) {
      expect(log.wins, isEmpty);
      // Existed before: saved with no counts rather than left stale.
      expect(log.counters['2026-12-27|content']!.counts, isEmpty);
      expect(log.body['2027-01-01']!.weightKg, 83);
    },
  );

  blocTest<CheckinCubit, CheckinState>(
    'with Claude\'s review already written, extras are still saved (own tables)',
    setUp: () =>
        when(() => reviews.cached(any()))
            .thenReturn(WeeklyReview(userId: 'u', weekStart: bodyWeek, summary: 'x')),
    build: () => build(bodyFriday),
    act: (c) async {
      await c.load();
      c.setWin(0, 'انتصار');
      await c.finish();
    },
    verify: (c) {
      expect(c.state.status, CheckinStatus.saved);
      verifyNever(() => reviews.saveUserReview(any()));
      expect(log.wins.single.text, 'انتصار');
    },
  );
}
