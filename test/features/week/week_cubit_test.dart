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
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/tasks_repository.dart';
import 'package:yawmi/features/week/presentation/week_cubit.dart';
import 'package:yawmi/features/week/presentation/week_state.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Tasks extends Mock implements TasksRepository {}

class _Reviews extends Mock implements ReviewsRepository {}

final start = DateTime(2026, 12, 6);
const religion = Area(id: 'religion', nameAr: 'الدين', sort: 1, phaseStart: 1);
const english = Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2);

RoadmapItem item(String id, String area, RoadmapKind kind, int? period) =>
    RoadmapItem(id: id, areaId: area, kind: kind, period: period, title: id);

final items = [
  item('r-w1', 'religion', RoadmapKind.week, 1),
  item('r-w2', 'religion', RoadmapKind.week, 2),
  item('r-m4', 'religion', RoadmapKind.month, 4),
  item('r-ms', 'religion', RoadmapKind.milestone, null),
  item('e-w1', 'english', RoadmapKind.week, 1),
  item('e-m4', 'english', RoadmapKind.month, 4),
];

Task task(String id, {bool done = false}) => Task(
  id: id,
  userId: 'u',
  weekStart: start,
  title: id,
  done: done,
  createdAt: DateTime(2026, 12, 6, 10),
);

void main() {
  late _Profile profile;
  late _Areas areas;
  late _Roadmap roadmap;
  late _Tasks tasks;
  late _Reviews reviews;

  setUpAll(() {
    registerFallbackValue(ItemStatus.todo);
    registerFallbackValue(task('fallback'));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    profile = _Profile();
    areas = _Areas();
    roadmap = _Roadmap();
    tasks = _Tasks();
    reviews = _Reviews();
    final p = Profile(userId: 'u', programStart: start);
    when(() => profile.current()).thenReturn(p);
    when(() => profile.refresh()).thenAnswer((_) async => p);
    when(() => areas.cached()).thenReturn([religion, english]);
    when(() => areas.refresh()).thenAnswer((_) async => [religion, english]);
    when(() => roadmap.cachedItems()).thenReturn(items);
    when(() => roadmap.refreshItems()).thenAnswer((_) async => items);
    when(() => roadmap.cachedProgress()).thenReturn({'r-w1': ItemStatus.done});
    when(() => roadmap.refreshProgress()).thenAnswer((_) async => {});
    when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
    when(() => roadmap.setStatus(any(), any())).thenAnswer((_) async {});
    when(() => tasks.cachedForWeek(any())).thenReturn([task('t1')]);
    when(() => tasks.refreshForWeek(any())).thenAnswer((_) async => []);
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
  });

  WeekCubit build(DateTime today) =>
      WeekCubit(profile, areas, roadmap, tasks, reviews, today: () => today);

  blocTest<WeekCubit, WeekState>(
    'cache-first load groups week items by active areas only (phase 1 hides english)',
    build: () => build(DateTime(2026, 12, 8)),
    act: (c) => c.load(),
    verify: (c) {
      final s = c.state;
      expect(s.loading, isFalse);
      expect(s.position!.week, 1);
      expect(s.position!.phase, 1);
      expect(s.position!.weekStart, start);
      expect(s.groups.map((g) => g.area.id), ['religion']);
      expect(s.groups.single.items.map((i) => i.id), ['r-w1']);
      expect(s.totalCount, 2); // 1 item + 1 task
      expect(s.doneCount, 1);
      verify(() => roadmap.refreshItems()).called(1);
      verify(() => roadmap.refreshProgress()).called(1);
      verify(() => tasks.refreshForWeek(start)).called(1);
      verify(() => reviews.refresh(start)).called(1);
    },
  );

  test('first emit comes from cache before any refresh completes', () async {
    when(() => roadmap.refreshItems())
        .thenAnswer((_) => Future.delayed(const Duration(milliseconds: 50), () => items));
    final cubit = build(DateTime(2026, 12, 8));
    final future = cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.groups, isNotEmpty);
    await future;
    await cubit.close();
  });

  blocTest<WeekCubit, WeekState>(
    'before the start: week 1 preview, hasStarted false',
    build: () => build(DateTime(2026, 12, 5)),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.position!.week, 1);
      expect(c.state.position!.hasStarted, isFalse);
    },
  );

  blocTest<WeekCubit, WeekState>(
    'after week 12 picks month items (week 13 → month 4) for all active areas',
    build: () => build(start.add(const Duration(days: 12 * 7))), // week 13, phase 3
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.position!.week, 13);
      expect(c.state.position!.month, 4);
      final ids = c.state.groups.expand((g) => g.items).map((i) => i.id).toSet();
      expect(ids, {'r-m4', 'e-m4'});
    },
  );

  blocTest<WeekCubit, WeekState>(
    'cycleStatus is optimistic and calls the repository',
    build: () => build(DateTime(2026, 12, 8)),
    seed: () => const WeekState(loading: false, progress: {'x': ItemStatus.doing}),
    act: (c) => c.cycleStatus('x'),
    expect: () => [isA<WeekState>().having((s) => s.statusOf('x'), 'status', ItemStatus.done)],
    verify: (_) => verify(() => roadmap.setStatus('x', ItemStatus.done)).called(1),
  );

  blocTest<WeekCubit, WeekState>(
    'cycleStatus wraps done back to todo',
    build: () => build(DateTime(2026, 12, 8)),
    seed: () => const WeekState(loading: false, progress: {'x': ItemStatus.done}),
    act: (c) => c.cycleStatus('x'),
    verify: (c) {
      expect(c.state.statusOf('x'), ItemStatus.todo);
      verify(() => roadmap.setStatus('x', ItemStatus.todo)).called(1);
    },
  );

  group('free tasks', () {
    blocTest<WeekCubit, WeekState>(
      'addTask adds to this week via the repository',
      setUp: () => when(
        () => tasks.add(
          weekStart: any(named: 'weekStart'),
          title: any(named: 'title'),
          areaId: any(named: 'areaId'),
        ),
      ).thenAnswer((_) async => task('new')),
      build: () => build(DateTime(2026, 12, 8)),
      act: (c) async {
        await c.load();
        await c.addTask('  new  ', areaId: 'religion');
      },
      verify: (c) {
        expect(c.state.tasks.map((t) => t.id), ['t1', 'new']);
        verify(() => tasks.add(weekStart: start, title: 'new', areaId: 'religion')).called(1);
      },
    );

    blocTest<WeekCubit, WeekState>(
      'addTask ignores blank titles',
      build: () => build(DateTime(2026, 12, 8)),
      act: (c) async {
        await c.load();
        await c.addTask('   ');
      },
      verify: (_) => verifyNever(
        () => tasks.add(
          weekStart: any(named: 'weekStart'),
          title: any(named: 'title'),
          areaId: any(named: 'areaId'),
        ),
      ),
    );

    blocTest<WeekCubit, WeekState>(
      'toggleTask replaces the task with the toggled one',
      setUp: () => when(() => tasks.toggle(any())).thenAnswer((_) async => task('t1', done: true)),
      build: () => build(DateTime(2026, 12, 8)),
      act: (c) async {
        await c.load();
        await c.toggleTask(c.state.tasks.single);
      },
      verify: (c) {
        expect(c.state.tasks.single.done, isTrue);
        expect(c.state.doneCount, 2);
      },
    );

    blocTest<WeekCubit, WeekState>(
      'deleteTask removes it and calls the repository',
      setUp: () => when(() => tasks.delete(any())).thenAnswer((_) async {}),
      build: () => build(DateTime(2026, 12, 8)),
      act: (c) async {
        await c.load();
        await c.deleteTask('t1');
      },
      verify: (c) {
        expect(c.state.tasks, isEmpty);
        verify(() => tasks.delete('t1')).called(1);
      },
    );
  });
}
