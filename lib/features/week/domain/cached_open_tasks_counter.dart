import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../roadmap/domain/item_status.dart';
import '../../roadmap/domain/roadmap_repository.dart';
import 'open_tasks_counter.dart';
import 'open_week_titles.dart';
import 'tasks_repository.dart';
import 'week_plan.dart';

/// Counts (and names) open items of a week purely from cache, so the 07:30
/// notification and Today's main-task picker work without any network call.
class CachedOpenTasksCounter implements OpenTasksCounter, OpenWeekTitles {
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

  @override
  List<String> openTitles(DateTime date, {int limit = 6}) {
    final pos = WeekPosition.of(ProgramCalendar(_profile.current().programStart), date);
    final active = WeekPlan.activeAreas(_areas.cached(), pos.phase).map((a) => a.id).toSet();
    final progress = _roadmap.cachedProgress();
    final items = WeekPlan.itemsForWeek(
      _roadmap.cachedItems(),
      pos.week,
    ).where((i) => active.contains(i.areaId) && progress[i.id] != ItemStatus.done).toList();
    final doing = items.where((i) => progress[i.id] == ItemStatus.doing);
    final todo = items.where((i) => progress[i.id] != ItemStatus.doing);
    final tasks = _tasks.cachedForWeek(pos.weekStart).where((t) => !t.done);
    final out = <String>{
      for (final i in doing) i.title.trim(),
      for (final i in todo) i.title.trim(),
      for (final t in tasks) t.title.trim(),
    }..remove('');
    return out.take(limit).toList();
  }
}
