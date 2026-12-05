import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../roadmap/domain/roadmap_repository.dart';
import '../domain/reviews_repository.dart';
import '../domain/task.dart';
import '../domain/tasks_repository.dart';
import '../domain/week_plan.dart';
import 'week_state.dart';

class WeekCubit extends Cubit<WeekState> {
  WeekCubit(
    this._profile,
    this._areas,
    this._roadmap,
    this._tasks,
    this._reviews, {
    DateTime Function()? today,
  }) : _today = today ?? Dates.today,
       super(const WeekState()) {
    // A status tapped on the Roadmap tab should show here too.
    _progressSub = _roadmap.progressChanges.listen((_) {
      if (!isClosed) emit(state.copyWith(progress: _roadmap.cachedProgress()));
    });
  }

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final TasksRepository _tasks;
  final ReviewsRepository _reviews;
  final DateTime Function() _today;
  late final StreamSubscription<void> _progressSub;

  /// Cache-first: paint instantly from Hive, then refresh everything from
  /// Supabase in parallel and repaint. Network errors keep the cached view.
  Future<void> load() async {
    final cachedState = _fromCache();
    emit(cachedState);
    final weekStart = cachedState.position!.weekStart;
    try {
      await Future.wait<Object?>([
        _profile.refresh(),
        _areas.refresh(),
        _roadmap.refreshItems(),
        _roadmap.refreshProgress(),
        _tasks.refreshForWeek(weekStart),
        _reviews.refresh(weekStart),
      ]);
      // A refreshed profile may move program_start → different week.
      final fresh = _position();
      if (fresh.weekStart != weekStart) {
        await Future.wait<Object?>([
          _tasks.refreshForWeek(fresh.weekStart),
          _reviews.refresh(fresh.weekStart),
        ]);
      }
    } catch (_) {
      // Repositories already fall back to cache; nothing else to do.
    }
    if (!isClosed) emit(_fromCache());
  }

  /// todo → doing → done → todo. UI first, then cache + sync.
  Future<void> cycleStatus(String itemId) async {
    final next = state.statusOf(itemId).next;
    emit(state.copyWith(progress: {...state.progress, itemId: next}));
    await _roadmap.setStatus(itemId, next);
  }

  Future<void> addTask(String title, {String? areaId}) async {
    final pos = state.position;
    final trimmed = title.trim();
    if (pos == null || trimmed.isEmpty) return;
    final task = await _tasks.add(weekStart: pos.weekStart, title: trimmed, areaId: areaId);
    emit(state.copyWith(tasks: [...state.tasks, task]));
  }

  Future<void> toggleTask(Task task) async {
    final updated = await _tasks.toggle(task);
    emit(state.copyWith(tasks: [for (final t in state.tasks) t.id == task.id ? updated : t]));
  }

  Future<void> deleteTask(String id) async {
    emit(state.copyWith(tasks: state.tasks.where((t) => t.id != id).toList()));
    await _tasks.delete(id);
  }

  WeekPosition _position() =>
      WeekPosition.of(ProgramCalendar(_profile.current().programStart), _today());

  WeekState _fromCache() {
    final pos = _position();
    final active = WeekPlan.activeAreas(_areas.cached(), pos.phase);
    final items = WeekPlan.itemsForWeek(_roadmap.cachedItems(), pos.week);
    final groups = [
      for (final area in active)
        AreaItems(area: area, items: items.where((i) => i.areaId == area.id).toList()),
    ].where((g) => g.items.isNotEmpty).toList();
    return WeekState(
      loading: false,
      position: pos,
      activeAreas: active,
      groups: groups,
      progress: _roadmap.cachedProgress(),
      tasks: _tasks.cachedForWeek(pos.weekStart),
      review: _reviews.cached(pos.weekStart),
    );
  }

  @override
  Future<void> close() async {
    await _progressSub.cancel();
    return super.close();
  }
}
