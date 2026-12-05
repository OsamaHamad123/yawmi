import 'dart:async';

import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/tasks_repository.dart';
import 'package:yawmi/features/week/domain/week_focus.dart';
import 'package:yawmi/features/week/domain/week_focus_repository.dart';

/// In-memory weekly plan (H6), keyed by date key.
class FakeWeekFocusRepository implements WeekFocusRepository {
  final plans = <String, WeekFocus>{};
  int saves = 0;

  @override
  WeekFocus? cached(DateTime weekStart) => plans[Dates.key(weekStart)];

  @override
  Future<WeekFocus?> refresh(DateTime weekStart) async => cached(weekStart);

  @override
  Future<void> save(DateTime weekStart, List<String> itemIds) async {
    saves++;
    plans[Dates.key(weekStart)] = WeekFocus(
      userId: 'u',
      weekStart: weekStart,
      focusItemIds: itemIds,
    );
  }
}

/// In-memory free tasks with a working [moveToWeek] (H3).
class FakeTasksRepository implements TasksRepository {
  FakeTasksRepository(List<Task> initial) : tasks = {for (final t in initial) t.id: t};

  final Map<String, Task> tasks;
  final moves = <(String, DateTime)>[];
  final _changes = StreamController<void>.broadcast();

  Future<void> dispose() => _changes.close();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<Task> cachedForWeek(DateTime weekStart) =>
      tasks.values.where((t) => t.weekStart == weekStart).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<List<Task>> refreshForWeek(DateTime weekStart) async => cachedForWeek(weekStart);

  @override
  Future<Task> moveToWeek(Task task, DateTime weekStart) async {
    moves.add((task.id, weekStart));
    final moved = task.copyWith(weekStart: weekStart);
    tasks[task.id] = moved;
    _changes.add(null);
    return moved;
  }

  @override
  Future<Task> add({required DateTime weekStart, required String title, String? areaId}) =>
      throw UnimplementedError();

  @override
  Future<Task> toggle(Task task) async {
    final t = task.copyWith(done: !task.done);
    tasks[t.id] = t;
    return t;
  }

  @override
  Future<void> delete(String id) async => tasks.remove(id);

  @override
  Future<void> restore(Task task) async => tasks[task.id] = task;
}
