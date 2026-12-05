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
import 'package:yawmi/features/roadmap/presentation/roadmap_cubit.dart';
import 'package:yawmi/features/roadmap/presentation/roadmap_state.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

void main() {
  late _Profile profile;
  late _Areas areas;
  late _Roadmap roadmap;
  final start = DateTime(2026, 12, 6);
  const items = [
    RoadmapItem(id: 'w1', areaId: 'a', kind: RoadmapKind.week, period: 1, title: 'w1'),
    RoadmapItem(id: 'w2', areaId: 'a', kind: RoadmapKind.week, period: 2, title: 'w2'),
    RoadmapItem(id: 'm4', areaId: 'a', kind: RoadmapKind.month, period: 4, title: 'm4'),
    RoadmapItem(id: 'ms', areaId: 'a', kind: RoadmapKind.milestone, title: 'ms'),
  ];

  setUpAll(() => registerFallbackValue(ItemStatus.todo));

  setUp(() {
    profile = _Profile();
    areas = _Areas();
    roadmap = _Roadmap();
    final p = Profile(userId: 'u', programStart: start);
    when(profile.current).thenReturn(p);
    when(profile.refresh).thenAnswer((_) async => p);
    const list = [
      Area(id: 'a', nameAr: 'a', sort: 1, phaseStart: 1),
      Area(id: 'b', nameAr: 'b', sort: 2, phaseStart: 3),
    ];
    when(areas.cached).thenReturn(list);
    when(areas.refresh).thenAnswer((_) async => list);
    when(roadmap.cachedItems).thenReturn(items);
    when(roadmap.refreshItems).thenAnswer((_) async => items);
    when(roadmap.cachedProgress).thenReturn({'w1': ItemStatus.done});
    when(roadmap.refreshProgress).thenAnswer((_) async => {});
    when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
    when(() => roadmap.setStatus(any(), any())).thenAnswer((_) async {});
  });

  blocTest<RoadmapCubit, RoadmapState>(
    'load builds per-area summaries with progress and active flag',
    build: () => RoadmapCubit(profile, areas, roadmap, today: () => DateTime(2026, 12, 7)),
    act: (c) => c.load(),
    verify: (c) {
      final s = c.state.summaries;
      expect(s.first.total, 4);
      expect(s.first.done, 1);
      expect(s.first.ratio, 0.25);
      expect(s.first.active, isTrue);
      expect(s.last.active, isFalse);
      expect(s.last.total, 0);
      expect(c.state.byPeriod('a', RoadmapKind.week).keys, [1, 2]);
      expect(c.state.itemsOf('a', RoadmapKind.milestone).single.id, 'ms');
      expect(c.state.started, isTrue);
      expect(c.state.programStart, start);
    },
  );

  blocTest<RoadmapCubit, RoadmapState>(
    'before program_start the state is a preview of week 1',
    build: () => RoadmapCubit(profile, areas, roadmap, today: () => DateTime(2026, 12, 2)),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.started, isFalse);
      expect(c.state.week, 1);
      expect(c.state.phase, 1);
    },
  );

  blocTest<RoadmapCubit, RoadmapState>(
    'cycleStatus is optimistic and calls the repository',
    build: () => RoadmapCubit(profile, areas, roadmap, today: () => DateTime(2026, 12, 7)),
    seed: () => const RoadmapState(loading: false),
    act: (c) => c.cycleStatus('w2'),
    expect: () => [isA<RoadmapState>().having((s) => s.statusOf('w2'), 'status', ItemStatus.doing)],
    verify: (_) => verify(() => roadmap.setStatus('w2', ItemStatus.doing)).called(1),
  );
}
