import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/week/domain/cached_open_tasks_counter.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/tasks_repository.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Tasks extends Mock implements TasksRepository {}

void main() {
  test('counts open items of active areas + open free tasks', () {
    final start = DateTime(2026, 12, 6);
    final profile = _Profile();
    final areas = _Areas();
    final roadmap = _Roadmap();
    final tasks = _Tasks();
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    when(areas.cached).thenReturn(const [
      Area(id: 'a', nameAr: 'a', sort: 1, phaseStart: 1),
      Area(id: 'b', nameAr: 'b', sort: 2, phaseStart: 2), // inactive in week 1
    ]);
    when(roadmap.cachedItems).thenReturn(const [
      RoadmapItem(id: '1', areaId: 'a', kind: RoadmapKind.week, period: 1, title: '1'),
      RoadmapItem(id: '2', areaId: 'a', kind: RoadmapKind.week, period: 1, title: '2'),
      RoadmapItem(id: '3', areaId: 'a', kind: RoadmapKind.week, period: 2, title: '3'),
      RoadmapItem(id: '4', areaId: 'b', kind: RoadmapKind.week, period: 1, title: '4'),
    ]);
    when(roadmap.cachedProgress).thenReturn({'1': ItemStatus.done, '2': ItemStatus.doing});
    when(() => tasks.cachedForWeek(start)).thenReturn([
      Task(id: 't1', userId: 'u', weekStart: start, title: 't', createdAt: start),
      Task(id: 't2', userId: 'u', weekStart: start, title: 't', done: true, createdAt: start),
    ]);

    final counter = CachedOpenTasksCounter(
      profile,
      areas,
      roadmap,
      tasks,
      today: () => DateTime(2026, 12, 9),
    );

    expect(counter.openThisWeek(), 2); // item 2 + task t1
  });
}
