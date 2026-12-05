import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/stats_repository.dart';

class SupabaseStatsRepository implements StatsRepository {
  SupabaseStatsRepository(this._client, this._store, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final AuthRepository _auth;
  static const _box = 'days';

  @override
  late final Stream<void> changes = _store.watch(const [_box]);

  @override
  List<DayLog> cachedDays(DateTime from, DateTime to) {
    final a = Dates.dateOnly(from);
    final b = Dates.dateOnly(to);
    return _store
        .values(_box)
        .map(DayLog.fromJson)
        .where((d) => !d.date.isBefore(a) && !d.date.isAfter(b))
        .toList();
  }

  @override
  Future<List<DayLog>> refreshDays(DateTime from, DateTime to) async {
    final uid = _auth.userId;
    if (uid == null) return cachedDays(from, to);
    try {
      final rows = await _client
          .from(_box)
          .select()
          .eq('user_id', uid)
          .gte('date', Dates.key(from))
          .lte('date', Dates.key(to));
      final pending = _pendingDayKeys();
      final fresh = <String, Map<String, dynamic>>{};
      for (final r in rows) {
        final key = Dates.key(DayLog.fromJson(r).date);
        // A day edited offline (still in the SyncQueue) is newer locally than
        // on the server: overwriting it would undo the user's edit.
        if (pending.contains(key)) continue;
        // fromServer: keeps local late marks while the server has no
        // late_prayers column yet (migration 20261206000400).
        fresh[key] = DayLog.fromServer(r, cached: _store.get(_box, key)).toJson();
      }
      await _store.putAll(_box, fresh);
    } catch (_) {
      // Offline: keep using the cache.
    }
    return cachedDays(from, to);
  }

  /// Date keys of `days` rows that still have an unsent write.
  Set<String> _pendingDayKeys() => {
    for (final op in _store.values('sync_queue'))
      if (op['table'] == _box && op['row'] is Map) ?(op['row'] as Map)['date'] as String?,
  };
}
