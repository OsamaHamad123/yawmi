import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_state.dart';
import 'package:yawmi/features/week/presentation/week_cubit.dart';
import 'package:yawmi/features/week/presentation/week_state.dart';

import 'fake_week_plan_repos.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Reviews extends Mock implements ReviewsRepository {}

class _Days extends Mock implements StatsRepository {}

final start = DateTime(2026, 12, 6);
final next = DateTime(2026, 12, 13);
final friday = DateTime(2026, 12, 11);

RoadmapItem item(String id, int period) => RoadmapItem(
  id: id,
  areaId: 'religion',
  kind: RoadmapKind.week,
  period: period,
  title: 'بند $id',
);

Task task(String id, {bool done = false, TaskSource source = TaskSource.user}) => Task(
  id: id,
  userId: 'u',
  weekStart: start,
  title: 'مهمة $id',
  done: done,
  source: source,
  createdAt: DateTime(2026, 12, 6, 10).add(Duration(minutes: id.codeUnitAt(0))),
);

/// H3 (move a free task), H6 (planning in the check-in) and H1 (the focus
/// on top of Week).
void main() {
  late _Profile profile;
  late _Areas areas;
  late _Roadmap roadmap;
  late _Reviews reviews;
  late _Days days;
  late FakeWeekFocusRepository plans;
  late FakeTasksRepository tasks;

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
    plans = FakeWeekFocusRepository();
    tasks = FakeTasksRepository([task('a'), task('b', done: true), task('c')]);
    addTearDown(tasks.dispose);
    final p = Profile(userId: 'u', programStart: start);
    when(profile.current).thenReturn(p);
    when(profile.refresh).thenAnswer((_) async => p);
    const areaList = [Area(id: 'religion', nameAr: 'الدين', sort: 1, phaseStart: 1)];
    when(areas.cached).thenReturn(areaList);
    when(areas.refresh).thenAnswer((_) async => areaList);
    final items = [item('r1', 1), item('r2', 1), item('n1', 2), item('n2', 2), item('n3', 2)];
    when(roadmap.cachedItems).thenReturn(items);
    when(roadmap.refreshItems).thenAnswer((_) async => items);
    when(roadmap.cachedProgress).thenReturn({'r2': ItemStatus.done});
    when(roadmap.refreshProgress).thenAnswer((_) async => {});
    when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
    when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
    when(() => days.cachedDays(any(), any())).thenReturn(const []);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => []);
  });

  group('WeekCubit', () {
    WeekCubit build() => WeekCubit(
      profile,
      areas,
      roadmap,
      tasks,
      reviews,
      days,
      focus: plans,
      today: () => DateTime(2026, 12, 8),
      now: () => DateTime(2026, 12, 8, 10),
    );

    test('H1: the focus picked last Friday, in order', () async {
      await plans.save(start, ['r2', 'gone', 'r1']);
      final c = build();
      await c.load();
      expect(c.state.focus.map((i) => i.id), ['r2', 'r1']);
      await c.close();
    });

    test('no plan: no focus', () async {
      final c = build();
      await c.load();
      expect(c.state.focus, isEmpty);
      await c.close();
    });

    blocTest<WeekCubit, WeekState>(
      'H3: move to next Sunday, then undo puts it back in order',
      build: build,
      act: (c) async {
        await c.load();
        await c.moveTaskToNextWeek(tasks.tasks['a']!);
        expect(c.state.tasks.map((t) => t.id), ['b', 'c']);
        expect(tasks.tasks['a']!.weekStart, next);
        await c.undoMoveTask(task('a'));
      },
      verify: (c) {
        expect(c.state.tasks.map((t) => t.id), ['a', 'b', 'c']);
        expect(tasks.tasks['a']!.weekStart, start);
        expect(tasks.moves, [('a', next), ('a', start)]);
      },
    );
  });

  group('CheckinCubit planning (H6)', () {
    CheckinCubit build() => CheckinCubit(
      profile,
      areas,
      roadmap,
      reviews,
      days,
      plan: plans,
      tasks: tasks,
      today: () => friday,
    );

    test('open tasks add a skippable carry-over step after the focus', () async {
      final c = build();
      await c.load();
      expect(c.state.stepKinds.last, CheckinStep.carryOver);
      expect(c.state.carryOptions.map((t) => t.id), ['a', 'c']); // b is done
      expect(c.state.focusOptions.map((o) => o.id), ['n1', 'n2', 'n3']);
      while (!c.state.isLast) {
        c.next();
      }
      expect(c.state.canSkip, isTrue);
      c.toggleCarry('c');
      expect(c.state.canSkip, isFalse);
      await c.close();
    });

    test('no open tasks: no carry-over step', () async {
      tasks.tasks.removeWhere((id, t) => !t.done);
      final c = build();
      await c.load();
      expect(c.state.stepKinds, isNot(contains(CheckinStep.carryOver)));
      await c.close();
    });

    test('finish saves next week\'s focus by id and moves the carried tasks', () async {
      final c = build();
      await c.load();
      c
        ..toggleFocus('بند n3')
        ..toggleFocus('بند n1')
        ..toggleCarry('c');
      await c.finish();
      expect(c.state.status, CheckinStatus.saved);
      expect(plans.cached(next)!.focusItemIds, ['n3', 'n1']);
      expect(tasks.moves, [('c', next)]);
      expect(tasks.tasks['a']!.weekStart, start);
      await c.close();
    });

    test('the plan is saved even when Claude already reviewed the week', () async {
      when(() => reviews.cached(any()))
          .thenReturn(WeeklyReview(userId: 'u', weekStart: start, summary: 'تمام'));
      final c = build();
      await c.load();
      c.toggleFocus('بند n2');
      await c.finish();
      verifyNever(() => reviews.saveUserReview(any()));
      expect(plans.cached(next)!.focusItemIds, ['n2']);
      await c.close();
    });

    test('nothing picked and no plan before: no empty plan row', () async {
      final c = build();
      await c.load();
      await c.finish();
      expect(plans.saves, 0);
      expect(tasks.moves, isEmpty);
      await c.close();
    });

    test('re-opening prefills the saved picks; unpicking all clears the plan', () async {
      await plans.save(next, ['n2']);
      final c = build();
      await c.load();
      expect(c.state.checkin!.focus, ['بند n2']);
      c.toggleFocus('بند n2');
      await c.finish();
      expect(plans.cached(next)!.focusItemIds, isEmpty);
      await c.close();
    });
  });
}
