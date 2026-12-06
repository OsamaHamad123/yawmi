import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../roadmap/domain/item_status.dart';
import '../../roadmap/domain/roadmap_repository.dart';
import '../../stats/domain/stats_repository.dart';
import '../domain/ai_review_service.dart';
import '../domain/reviews_repository.dart';
import '../domain/task.dart';
import '../domain/tasks_repository.dart';
import '../domain/week_focus_repository.dart';
import '../domain/week_log_stats.dart';
import '../domain/week_plan.dart';
import '../domain/weekly_checkin.dart';
import 'week_state.dart';

class WeekCubit extends Cubit<WeekState> {
  WeekCubit(
    this._profile,
    this._areas,
    this._roadmap,
    this._tasks,
    this._reviews,
    this._days, {
    DateTime Function()? today,
    DateTime Function()? now,
    this._focus,
    this._ai,
  }) : _today = today ?? Dates.today,
       _now = now ?? DateTime.now,
       super(const WeekState()) {
    // A status tapped on the Roadmap tab should show here too.
    _progressSub = _roadmap.progressChanges.listen((_) {
      if (!isClosed) emit(state.copyWith(progress: _roadmap.cachedProgress()));
    });
    // A task added from the (+) sheet while this tab is alive in the shell.
    _tasksSub = _tasks.changes.listen((_) {
      final pos = state.position;
      if (!isClosed && pos != null) {
        emit(state.copyWith(tasks: _tasks.cachedForWeek(pos.weekStart)));
      }
    });
  }

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final TasksRepository _tasks;
  final ReviewsRepository _reviews;

  /// Read-only `days` access (owned by Today, cached by Stats): the item
  /// metrics need the week's logs, nothing else.
  final StatsRepository _days;

  /// H1: the focus picked last Friday. Null in tests that don't use it.
  final WeekFocusRepository? _focus;

  /// Claude's on-demand review. Null in tests and the demo: no button.
  final AiReviewService? _ai;
  final DateTime Function() _today;
  final DateTime Function() _now;
  late final StreamSubscription<void> _progressSub;
  late final StreamSubscription<void> _tasksSub;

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
        _days.refreshDays(weekStart, Dates.addDays(weekStart, 6)),
        ?_focus?.refresh(weekStart),
      ]);
      // A refreshed profile may move program_start → different week.
      final fresh = _position();
      if (fresh.weekStart != weekStart) {
        await Future.wait<Object?>([
          _tasks.refreshForWeek(fresh.weekStart),
          _reviews.refresh(fresh.weekStart),
          _days.refreshDays(fresh.weekStart, Dates.addDays(fresh.weekStart, 6)),
          ?_focus?.refresh(fresh.weekStart),
        ]);
      }
    } catch (_) {
      // Repositories already fall back to cache; nothing else to do.
    }
    if (isClosed) return;
    emit(_fromCache());
    await _checkAiRequest();
  }

  /// Tap: todo → doing → done (done steps back to doing). UI first, then
  /// cache + sync.
  Future<void> cycleStatus(String itemId) => _setStatus(itemId, state.statusOf(itemId).next);

  /// Long-press: straight to done, or back to todo from done.
  Future<void> jumpStatus(String itemId) => _setStatus(itemId, state.statusOf(itemId).jump);

  Future<void> _setStatus(String itemId, ItemStatus next) async {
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

  /// Undo of [deleteTask]: same id, back in creation order.
  Future<void> restoreTask(Task task) async {
    final tasks = [...state.tasks.where((t) => t.id != task.id), task]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    emit(state.copyWith(tasks: tasks));
    await _tasks.restore(task);
  }

  /// H3: moves an open task to next week (next Sunday). Returns the moved
  /// task, or null when there is no week yet.
  Future<Task?> moveTaskToNextWeek(Task task) async {
    final pos = state.position;
    if (pos == null) return null;
    emit(state.copyWith(tasks: state.tasks.where((t) => t.id != task.id).toList()));
    return _tasks.moveToWeek(task, Dates.addDays(pos.weekStart, 7));
  }

  /// Undo of [moveTaskToNextWeek]: [task] as it was before the move.
  Future<void> undoMoveTask(Task task) async {
    final tasks = [...state.tasks.where((t) => t.id != task.id), task]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    emit(state.copyWith(tasks: tasks));
    await _tasks.moveToWeek(task, task.weekStart);
  }

  /// Queues a review of this week for Claude (written on the owner's plan
  /// within ~2 hours, then it shows on the next load).
  Future<void> requestAiReview() async {
    final ai = _ai;
    final pos = state.position;
    if (ai == null || pos == null) return;
    if (state.aiReview == AiReviewStatus.working || state.aiReview == AiReviewStatus.requested) {
      return;
    }
    emit(state.copyWith(aiReview: AiReviewStatus.working));
    final result = await ai.requestReview(pos.weekStart);
    if (isClosed) return;
    emit(
      state.copyWith(
        aiReview: result == AiReviewResult.queued
            ? AiReviewStatus.requested
            : AiReviewStatus.failed,
      ),
    );
  }

  /// After a load: a request still waiting shows as "requested".
  Future<void> _checkAiRequest() async {
    final ai = _ai;
    final pos = state.position;
    if (ai == null || pos == null || state.aiReview != AiReviewStatus.ready) return;
    if (await ai.isRequested(pos.weekStart) &&
        !isClosed &&
        state.aiReview == AiReviewStatus.ready) {
      emit(state.copyWith(aiReview: AiReviewStatus.requested));
    }
  }

  WeekPosition _position() =>
      WeekPosition.of(ProgramCalendar(_profile.current().programStart), _today());

  WeekState _fromCache() {
    final pos = _position();
    final all = _areas.cached();
    final active = WeekPlan.activeAreas(all, pos.phase);
    final allItems = _roadmap.cachedItems();
    final items = WeekPlan.itemsForWeek(allItems, pos.week);
    final groups = [
      for (final area in active)
        AreaItems(area: area, items: items.where((i) => i.areaId == area.id).toList()),
    ].where((g) => g.items.isNotEmpty).toList();
    return WeekState(
      loading: false,
      position: pos,
      activeAreas: active,
      inactiveCount: all.length - active.length,
      groups: groups,
      progress: _roadmap.cachedProgress(),
      tasks: _tasks.cachedForWeek(pos.weekStart),
      focus: WeekPlan.focusItems(allItems, _focus?.cached(pos.weekStart)?.focusItemIds),
      review: _reviews.cached(pos.weekStart),
      stats: WeekLogStats.of(
        weekStart: pos.weekStart,
        today: _today(),
        logs: _days.cachedDays(pos.weekStart, Dates.addDays(pos.weekStart, 6)),
      ),
      checkinWindowOpen: CheckinWindow.isOpen(_now()),
      aiReview: AiReviewStatus.initial(
        available: _ai != null,
        started: pos.hasStarted,
        review: _reviews.cached(pos.weekStart),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _progressSub.cancel();
    await _tasksSub.cancel();
    return super.close();
  }
}
