import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/day_repository.dart';
import 'local_write_tracker.dart';

class SupabaseDayRepository implements DayRepository {
  SupabaseDayRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  final _writes = LocalWriteTracker();

  static const _box = 'days';
  static const _table = 'days';

  String get _uid => _auth.userId ?? '';

  @override
  DayLog cachedDay(DateTime date) {
    final json = _store.get(_box, Dates.key(date));
    return json == null ? DayLog.empty(_uid, date) : DayLog.fromJson(json);
  }

  @override
  Future<DayLog> fetchDay(DateTime date) async {
    final key = Dates.key(date);
    final startedAt = _writes.mark();
    try {
      // Push our own pending edits first; if some are still stuck (offline),
      // the server copy is stale, so keep showing the cache.
      await _sync.flush();
      if (_sync.pendingCount > 0) return cachedDay(date);
      final row = await _client
          .from(_table)
          .select()
          .eq('user_id', _uid)
          .eq('date', key)
          .maybeSingle();
      if (row == null || _writes.writtenSince(key, startedAt)) return cachedDay(date);
      final day = DayLog.fromJson(row);
      await _store.put(_box, key, day.toJson());
      return day;
    } catch (_) {
      return cachedDay(date);
    }
  }

  @override
  Future<void> saveDay(DayLog day) async {
    final key = Dates.key(day.date);
    _writes.touched(key);
    final row = day.copyWith(userId: day.userId.isEmpty ? _uid : day.userId).toJson();
    await _store.put(_box, key, row);
    await _sync.upsert(_table, row, onConflict: 'user_id,date');
  }
}
