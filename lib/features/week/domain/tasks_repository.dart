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
}
