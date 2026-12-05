import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/task.dart';
import '../domain/tasks_repository.dart';

class SupabaseTasksRepository implements TasksRepository {
  SupabaseTasksRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  static const _box = 'tasks';
  static const _uuid = Uuid();

  @override
  List<Task> cachedForWeek(DateTime weekStart) {
    final key = Dates.key(weekStart);
    return _store.values(_box).where((j) => j['week_start'] == key).map(Task.fromJson).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<List<Task>> refreshForWeek(DateTime weekStart) async {
    final uid = _auth.userId;
    if (uid == null) return cachedForWeek(weekStart);
    try {
      // Pending offline writes go first so the server copy is up to date.
      await _sync.flush();
      if (_sync.pendingCount > 0) return cachedForWeek(weekStart);
      final rows = await _client
          .from('tasks')
          .select()
          .eq('user_id', uid)
          .eq('week_start', Dates.key(weekStart));
      final fresh = rows.map(Task.fromJson).toList();
      for (final old in cachedForWeek(weekStart)) {
        await _store.delete(_box, old.id);
      }
      await _store.putAll(_box, {for (final t in fresh) t.id: t.toJson()});
      return cachedForWeek(weekStart);
    } catch (_) {
      return cachedForWeek(weekStart);
    }
  }

  @override
  Future<Task> add({required DateTime weekStart, required String title, String? areaId}) async {
    final task = Task(
      id: _uuid.v4(),
      userId: _auth.userId ?? '',
      areaId: areaId,
      weekStart: Dates.dateOnly(weekStart),
      title: title,
      // Timestamps (not date keys) are stored in UTC for timestamptz.
      createdAt: DateTime.now().toUtc(),
    );
    await _save(task);
    return task;
  }

  @override
  Future<Task> toggle(Task task) async {
    final done = !task.done;
    final updated = task.copyWith(done: done, doneAt: done ? DateTime.now().toUtc() : null);
    await _save(updated);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    await _store.delete(_box, id);
    await _sync.delete('tasks', {'id': id});
  }

  Future<void> _save(Task task) async {
    await _store.put(_box, task.id, task.toJson());
    await _sync.upsert('tasks', task.toJson(), onConflict: 'id');
  }
}
