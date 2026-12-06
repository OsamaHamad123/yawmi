import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/work_client.dart';
import '../domain/work_hours_repository.dart';
import '../domain/work_session.dart';

/// Offline-first clients + hours (migration 20261213000100). Same shape as
/// the receivables repository: write to the cache first, queue the upsert
/// tagged `requiresColumn: 'id'` so a server without the tables parks the
/// op instead of dropping it.
class SupabaseWorkHoursRepository implements WorkHoursRepository {
  SupabaseWorkHoursRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const clientsTable = 'work_clients';
  static const sessionsTable = 'work_sessions';
  static const _tag = 'id';

  @override
  late final Stream<void> changes = _store.watch(const [clientsTable, sessionsTable]);

  @override
  String get userId => _auth.userId ?? '';

  @override
  List<WorkClient> cachedClients() =>
      _store.values(clientsTable).map(WorkClient.fromJson).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  List<WorkSession> cachedSessions() =>
      _store.values(sessionsTable).map(WorkSession.fromJson).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  @override
  Future<void> refresh() async {
    await _pull(clientsTable, (r) => WorkClient.fromJson(r).toJson());
    await _pull(sessionsTable, (r) => WorkSession.fromJson(r).toJson());
  }

  Future<void> _pull(
    String table,
    Map<String, dynamic> Function(Map<String, dynamic>) normalize,
  ) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = _store.keys(table).toList();
    try {
      final rows = await _client.from(table).select().eq('user_id', uid);
      final merge = mergeServerSlice(
        server: {for (final r in rows) r['id'] as String: normalize(r)},
        cachedBefore: cachedBefore,
        pending: {
          ..._sync.pendingValues(table, 'id'),
          for (final id in cachedBefore)
            if (_sync.isParked(table, 'id', id)) id,
        },
      );
      await _store.putAll(table, merge.put);
      for (final id in merge.delete) {
        await _store.delete(table, id);
      }
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  Future<void> _save(String table, String id, Map<String, dynamic> row) async {
    await _store.put(table, id, row);
    await _sync.upsert(table, row, onConflict: 'id', requiresColumn: _tag);
  }

  @override
  Future<void> saveClient(WorkClient client) => _save(clientsTable, client.id, client.toJson());

  @override
  Future<void> saveSession(WorkSession session) =>
      _save(sessionsTable, session.id, session.toJson());

  @override
  Future<void> deleteSession(String id) async {
    await _store.delete(sessionsTable, id);
    await _sync.delete(sessionsTable, {'id': id}, requiresColumn: _tag);
  }
}
