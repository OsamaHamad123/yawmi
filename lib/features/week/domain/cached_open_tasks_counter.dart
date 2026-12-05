import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../roadmap/domain/item_status.dart';
import '../../roadmap/domain/roadmap_repository.dart';
import 'open_tasks_counter.dart';
import 'tasks_repository.dart';
import 'week_plan.dart';

/// Counts open items of this week purely from cache, so the 07:30
/// notification can be built without any network call.
class CachedOpenTasksCounter implements OpenTasksCounter {
  CachedOpenTasksCounter(
    this._profile,
    this._areas,
    this._roadmap,
    this._tasks, {
    DateTime Function()? today,
  }) : _today = today ?? Dates.today;

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final TasksRepository _tasks;
  final DateTime Function() _today;

  @override
  int openThisWeek() {
    final pos = WeekPosition.of(ProgramCalendar(_profile.current().programStart), _today());
    final active = WeekPlan.activeAreas(_areas.cached(), pos.phase).map((a) => a.id).toSet();
    final progress = _roadmap.cachedProgress();
    final openItems = WeekPlan.itemsForWeek(
      _roadmap.cachedItems(),
      pos.week,
    ).where((i) => active.contains(i.areaId) && progress[i.id] != ItemStatus.done).length;
    final openTasks = _tasks.cachedForWeek(pos.weekStart).where((t) => !t.done).length;
    return openItems + openTasks;
  }
}
