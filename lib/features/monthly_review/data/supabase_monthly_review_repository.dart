import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/monthly_review.dart';
import '../domain/monthly_review_repository.dart';

/// Offline-first monthly reviews.
///
/// The table comes with migration 20261209000300 (not applied yet). Every
/// op is tagged `requiresColumn: 'month'`: on a server without the table
/// PostgREST answers "table not found" (PGRST205), which the SyncQueue
/// parks (newest per month wins) instead of dead-lettering. The next app
/// start after the migration replays them.
class SupabaseMonthlyReviewRepository implements MonthlyReviewRepository {
  SupabaseMonthlyReviewRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const table = 'monthly_reviews';

  @override
  late final Stream<void> changes = _store.watch(const [table]);

  @override
  List<MonthlyReview> cached() => _store.values(table).map(MonthlyReview.fromJson).toList();

  @override
  Future<void> refresh() async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = _store.keys(table).toList();
    try {
      final rows = await _client.from(table).select().eq('user_id', uid);
      final server = {
        for (final r in rows) r['month'] as String: MonthlyReview.fromJson(r).toJson(),
      };
      final pending = _sync.pendingValues(table, 'month');
      final merge = mergeServerSlice(
        server: server,
        cachedBefore: cachedBefore,
        pending: {
          for (final k in {...cachedBefore, ...server.keys})
            if (pending.contains(k) || _sync.isParked(table, 'month', k)) k,
        },
      );
      await _store.putAll(table, merge.put);
      for (final key in merge.delete) {
        await _store.delete(table, key);
      }
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  @override
  Future<void> save(MonthlyReview review) async {
    // An empty user_id (written before the session was restored) is filled
    // in by the SyncQueue when it sends.
    final clean = review.copyWith(
      userId: _auth.userId ?? '',
      month: MonthlyReview.monthOf(review.month),
      best: _text(review.best),
      oneChange: _text(review.oneChange),
      ratings: {
        for (final e in review.ratings.entries)
          if (e.value >= MonthlyReview.minRating && e.value <= MonthlyReview.maxRating)
            e.key: e.value,
      },
    );
    final row = clean.toJson();
    await _store.put(table, clean.cacheKey, row);
    await _sync.upsert(table, row, onConflict: 'user_id,month', requiresColumn: 'month');
  }

  /// Trimmed, capped at the server limit, null when blank.
  static String? _text(String? s) {
    final t = (s ?? '').trim();
    if (t.isEmpty) return null;
    return t.length > MonthlyReview.maxText ? t.substring(0, MonthlyReview.maxText) : t;
  }
}
