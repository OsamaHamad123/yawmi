import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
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
  static const _table = 'tasks';
  static const _uuid = Uuid();
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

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
    final cachedBefore = [for (final t in cachedForWeek(weekStart)) t.id];
    try {
      // Pending offline writes go first so the server copy is up to date.
      await _sync.flush();
      final rows = await _client
          .from(_table)
          .select()
          .eq('user_id', uid)
          .eq('week_start', Dates.key(weekStart));
      // Per-row pending check: one stuck op no longer hides Claude's new
      // Friday tasks; only rows changed offline keep their local copy.
      final merge = mergeServerSlice(
        server: {for (final t in rows.map(Task.fromJson)) t.id: t.toJson()},
        cachedBefore: cachedBefore,
        pending: _sync.pendingValues(_table, 'id'),
      );
      await _store.putAll(_box, merge.put);
      for (final id in merge.delete) {
        await _store.delete(_box, id);
      }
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
    await _store.put(_box, task.id, task.toJson());
    await _sync.upsert(_table, task.toJson(), onConflict: 'id');
    _changes.add(null);
    return task;
  }

  @override
  Future<Task> toggle(Task task) async {
    final done = !task.done;
    final updated = task.copyWith(done: done, doneAt: done ? DateTime.now().toUtc() : null);
    final json = updated.toJson();
    await _store.put(_box, updated.id, json);
    // Patch only done/done_at: a full-row upsert from a stale cache would
    // erase a title/details edit Claude made on the server meanwhile.
    await _sync.upsert(_table, {
      'id': updated.id,
      'user_id': updated.userId,
      'done': json['done'],
      'done_at': json['done_at'],
    }, onConflict: 'id');
    _changes.add(null);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    await _store.delete(_box, id);
    await _sync.delete(_table, {'id': id});
    _changes.add(null);
  }

  @override
  Future<Task> moveToWeek(Task task, DateTime weekStart) async {
    final moved = task.copyWith(weekStart: Dates.dateOnly(weekStart));
    final json = moved.toJson();
    await _store.put(_box, moved.id, json);
    // Patch only week_start, like toggle: keeps a server-side edit of the
    // title (Claude) and a done flag set on another device.
    await _sync.upsert(_table, {
      'id': moved.id,
      'user_id': moved.userId,
      'week_start': json['week_start'],
    }, onConflict: 'id');
    _changes.add(null);
    return moved;
  }

  @override
  Future<void> restore(Task task) async {
    await _store.put(_box, task.id, task.toJson());
    await _sync.upsert(_table, task.toJson(), onConflict: 'id');
    _changes.add(null);
  }
}
