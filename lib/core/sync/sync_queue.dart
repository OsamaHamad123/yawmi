import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../storage/local_store.dart';

/// A pending write to Supabase.
enum SyncAction { upsert, delete }

/// Offline-first writes: repositories update the local cache first
/// (optimistic UI), then [enqueue] the server write here. The queue is
/// persisted in Hive, so nothing is lost if the app is killed offline.
/// [flush] replays ops in order; it stops at the first failure and retries
/// on the next flush (app start / resume / next write / periodic timer).
class SyncQueue {
  SyncQueue(this._store, this._client);

  final LocalStore _store;
  final SupabaseClient _client;
  static const _box = 'sync_queue';
  static const _uuid = Uuid();

  bool _flushing = false;
  Timer? _timer;

  /// Number of writes waiting for the network.
  int get pendingCount => _store.values(_box).length;

  /// Queue an upsert of [row] into [table]. [onConflict] = comma separated
  /// key columns (e.g. `user_id,date` for `days`).
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) =>
      _enqueue({
        'table': table,
        'action': SyncAction.upsert.name,
        'row': row,
        'on_conflict': ?onConflict,
      });

  /// Queue a delete of rows in [table] matching all of [match].
  Future<void> delete(String table, Map<String, Object> match) => _enqueue({
        'table': table,
        'action': SyncAction.delete.name,
        'match': match,
      });

  Future<void> _enqueue(Map<String, dynamic> op) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}_${_uuid.v4()}';
    await _store.put(_box, id, op);
    unawaited(flush());
  }

  /// Replays queued ops in insertion order. Safe to call any time.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      final entries = _store.entries(_box).entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      for (final e in entries) {
        final ok = await _run(e.value);
        if (!ok) break;
        await _store.delete(_box, e.key);
      }
    } finally {
      _flushing = false;
    }
  }

  /// Flushes every [interval] while the app is running.
  void startPeriodic({Duration interval = const Duration(minutes: 1)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => unawaited(flush()));
  }

  void dispose() => _timer?.cancel();

  Future<bool> _run(Map<String, dynamic> op) async {
    final table = op['table'] as String;
    try {
      if (op['action'] == SyncAction.upsert.name) {
        await _client.from(table).upsert(
              Map<String, dynamic>.from(op['row'] as Map),
              onConflict: op['on_conflict'] as String?,
            );
      } else {
        var q = _client.from(table).delete();
        (op['match'] as Map).forEach((k, v) => q = q.eq(k as String, v as Object));
        await q;
      }
      return true;
    } on PostgrestException catch (e) {
      // A server-side rejection (constraint, RLS) will never succeed on retry:
      // drop it instead of blocking the whole queue forever.
      debugPrint('SyncQueue: dropping op on $table: ${e.message}');
      return true;
    } catch (e) {
      // Network / auth refresh errors: keep the op and retry later.
      debugPrint('SyncQueue: will retry $table: $e');
      return false;
    }
  }
}
