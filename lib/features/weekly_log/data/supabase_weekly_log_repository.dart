import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/weekly_log_models.dart';
import '../domain/weekly_log_repository.dart';

/// Offline-first area counters, wins and body check-ins.
///
/// The three tables come with migration 20261208000400 (not applied yet).
/// Every op is tagged `requiresColumn` with one of the table's key columns:
/// on a server without the table PostgREST answers "table not found"
/// (PGRST205), which the SyncQueue treats like a missing column and parks
/// the op (newest per row wins) instead of dead-lettering it. Once the
/// migration is applied, the next app start replays them.
class SupabaseWeeklyLogRepository implements WeeklyLogRepository {
  SupabaseWeeklyLogRepository(
    this._client,
    this._store,
    this._sync,
    this._auth, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  final DateTime Function() _now;

  static const countersTable = 'area_counters';
  static const winsTable = 'wins';
  static const bodyTable = 'body_checkins';
  static const _uuid = Uuid();

  @override
  late final Stream<void> changes = _store.watch(const [countersTable, winsTable, bodyTable]);

  String get _uid => _auth.userId ?? '';

  @override
  List<AreaCounterEntry> cachedCounters() =>
      _store.values(countersTable).map(AreaCounterEntry.fromJson).toList();

  @override
  List<WinEntry> cachedWins() => _store.values(winsTable).map(WinEntry.fromJson).toList();

  @override
  List<BodyCheckin> cachedBody() => _store.values(bodyTable).map(BodyCheckin.fromJson).toList();

  @override
  Future<void> refresh() async {
    await _pull(
      countersTable,
      keyOf: (r) => AreaCounterEntry.fromJson(r).cacheKey,
      normalize: (r) => AreaCounterEntry.fromJson(r).toJson(),
      // Composite key: a pending write is known by its week.
      pendingKeys: _pendingByWeek,
    );
    await _pull(
      winsTable,
      keyOf: (r) => r['id'] as String,
      normalize: (r) => WinEntry.fromJson(r).toJson(),
      pendingKeys: (keys) => _pendingBy(winsTable, 'id', keys),
    );
    await _pull(
      bodyTable,
      keyOf: (r) => r['month'] as String,
      normalize: (r) => BodyCheckin.fromJson(r).toJson(),
      pendingKeys: (keys) => _pendingBy(bodyTable, 'month', keys),
    );
  }

  /// Whole-table pull: the server is the truth except rows with an unsent
  /// or parked local write.
  Future<void> _pull(
    String table, {
    required String Function(Map<String, dynamic>) keyOf,
    required Map<String, dynamic> Function(Map<String, dynamic>) normalize,
    required Set<String> Function(Iterable<String> keys) pendingKeys,
  }) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = _store.keys(table).toList();
    try {
      final rows = await _client.from(table).select().eq('user_id', uid);
      final server = {for (final r in rows) keyOf(r): normalize(r)};
      final merge = mergeServerSlice(
        server: server,
        cachedBefore: cachedBefore,
        pending: pendingKeys({...cachedBefore, ...server.keys}),
      );
      await _store.putAll(table, merge.put);
      for (final key in merge.delete) {
        await _store.delete(table, key);
      }
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  Set<String> _pendingBy(String table, String column, Iterable<String> keys) {
    final pending = _sync.pendingValues(table, column);
    return {
      for (final k in keys)
        if (pending.contains(k) || _sync.isParked(table, column, k)) k,
    };
  }

  Set<String> _pendingByWeek(Iterable<String> keys) {
    final pendingWeeks = _sync.pendingValues(countersTable, 'week_start');
    final parked = <String, bool>{};
    bool isParked(String week) =>
        parked[week] ??= _sync.isParked(countersTable, 'week_start', week);
    return {
      for (final k in keys)
        if (pendingWeeks.contains(_weekOf(k)) || isParked(_weekOf(k))) k,
    };
  }

  static String _weekOf(String cacheKey) => cacheKey.split('|').first;

  @override
  Future<void> saveCounters(AreaCounterEntry entry) async {
    // An empty user_id (written before the session was restored) is filled
    // in by the SyncQueue when it sends.
    final row = entry.copyWith(userId: _uid).toJson();
    await _store.put(countersTable, entry.cacheKey, row);
    await _sync.upsert(
      countersTable,
      row,
      onConflict: 'user_id,week_start,area_id',
      requiresColumn: 'area_id',
    );
  }

  @override
  Future<void> saveBody(BodyCheckin body) async {
    final row = body.copyWith(userId: _uid).toJson();
    await _store.put(bodyTable, Dates.key(body.month), row);
    await _sync.upsert(bodyTable, row, onConflict: 'user_id,month', requiresColumn: 'month');
  }

  @override
  Future<void> replaceWins(DateTime weekStart, List<String> texts) async {
    final wanted = texts.map((t) => t.trim()).where((t) => t.isNotEmpty).take(3).toList();
    final week = Dates.dateOnly(weekStart);
    final existing = cachedWins().where((w) => w.weekStart == week).toList()
      ..sort((a, b) => a.sort.compareTo(b.sort));
    for (var i = 0; i < wanted.length; i++) {
      final old = i < existing.length ? existing[i] : null;
      if (old != null && old.text == wanted[i] && old.sort == i + 1) continue;
      final win = WinEntry(
        id: old?.id ?? _uuid.v4(),
        userId: _uid,
        weekStart: week,
        text: wanted[i],
        sort: i + 1,
        createdAt: old?.createdAt ?? _now(),
      );
      final row = win.toJson();
      await _store.put(winsTable, win.id, row);
      await _sync.upsert(winsTable, row, onConflict: 'id', requiresColumn: 'id');
    }
    for (final extra in existing.skip(wanted.length)) {
      await _store.delete(winsTable, extra.id);
      await _sync.delete(winsTable, {'id': extra.id}, requiresColumn: 'id');
    }
  }
}
