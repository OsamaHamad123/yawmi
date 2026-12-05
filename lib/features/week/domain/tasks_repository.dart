import 'task.dart';

/// Free tasks of a program week. Writes are optimistic (cache first).
abstract interface class TasksRepository {
  /// Cached tasks of the week starting on [weekStart], oldest first.
  List<Task> cachedForWeek(DateTime weekStart);

  /// Fetches that week's tasks from Supabase. Falls back to cache offline.
  Future<List<Task>> refreshForWeek(DateTime weekStart);

  Future<Task> add({required DateTime weekStart, required String title, String? areaId});

  /// Flips `done` (and `doneAt`) and returns the updated task.
  Future<Task> toggle(Task task);

  Future<void> delete(String id);

  /// Puts a deleted [task] back (the undo of [delete]), same id.
  Future<void> restore(Task task);

  /// H3: moves [task] to the week starting on [weekStart] (e.g. the next
  /// Sunday) and returns the moved task. Moving it back is the undo.
  Future<Task> moveToWeek(Task task, DateTime weekStart);

  /// Fires after a write from anywhere (e.g. the quick-log (+) sheet), so a
  /// Week tab that is alive in the shell can repaint from cache.
  Stream<void> get changes;
}
