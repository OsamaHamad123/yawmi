import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/week_focus.dart';
import '../domain/week_focus_repository.dart';

/// `week_plans` (migration 20261209000200, not applied yet). Every write is
/// tagged `requiresColumn: 'week_start'`: on a server without the table
/// PostgREST answers "table not found", which the SyncQueue parks (newest
/// per row wins) instead of dead-lettering; the next start after the
/// migration replays it.
class SupabaseWeekFocusRepository implements WeekFocusRepository {
  SupabaseWeekFocusRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const box = 'week_plans';
  static const table = 'week_plans';
  static const maxItems = 3;

  @override
  WeekFocus? cached(DateTime weekStart) {
    final json = _store.get(box, Dates.key(weekStart));
    return json == null ? null : WeekFocus.fromJson(json);
  }

  @override
  Future<WeekFocus?> refresh(DateTime weekStart) async {
    final uid = _auth.userId;
    if (uid == null) return cached(weekStart);
    final key = Dates.key(weekStart);
    // A plan saved offline (or parked until the migration) wins.
    if (_sync.isPending(table, 'week_start', key) || _sync.isParked(table, 'week_start', key)) {
      return cached(weekStart);
    }
    try {
      final row = await _client
          .from(table)
          .select('user_id, week_start, focus_item_ids')
          .eq('user_id', uid)
          .eq('week_start', key)
          .maybeSingle();
      if (row == null) {
        await _store.delete(box, key);
        return null;
      }
      final plan = WeekFocus.fromJson(row);
      await _store.put(box, key, plan.toJson());
      return plan;
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
      return cached(weekStart);
    }
  }

  @override
  Future<void> save(DateTime weekStart, List<String> itemIds) async {
    final plan = WeekFocus(
      // Empty before the session is restored: the SyncQueue fills it in.
      userId: _auth.userId ?? '',
      weekStart: Dates.dateOnly(weekStart),
      focusItemIds: itemIds.toSet().take(maxItems).toList(),
    );
    final json = plan.toJson();
    await _store.put(box, Dates.key(weekStart), json);
    await _sync.upsert(table, json, onConflict: 'user_id,week_start', requiresColumn: 'week_start');
  }
}
