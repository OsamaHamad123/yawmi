import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/hifz_week.dart';
import '../domain/quran_progress.dart';
import '../domain/quran_repository.dart';

/// Offline-first `quran_progress` + `hifz_weeks` (migration 20261208000200).
///
/// Same pattern as the money v2.1 tables: cache first, then a queued
/// upsert tagged `requiresColumn`. While the tables don't exist the server
/// answers "table not found" (PGRST205) and the SyncQueue parks the op
/// (newest per row wins) instead of dead-lettering it; the next app start
/// after the migration replays it.
class SupabaseQuranRepository implements QuranRepository {
  SupabaseQuranRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const progressTable = 'quran_progress';
  static const hifzTable = 'hifz_weeks';

  @override
  late final Stream<void> changes = _store.watch(const [progressTable, hifzTable]);

  @override
  String get userId => _auth.userId ?? '';

  @override
  QuranProgress? cachedProgress() {
    final raw = _store.get(progressTable, QuranProgress.cacheKey);
    return raw == null ? null : QuranProgress.fromJson(raw);
  }

  @override
  List<HifzWeek> cachedHifzWeeks() =>
      _store.values(hifzTable).map(HifzWeek.fromJson).toList()
        ..sort((a, b) => b.weekStart.compareTo(a.weekStart));

  @override
  Future<void> refresh() async {
    await _pullProgress();
    await _pullHifz();
  }

  Future<void> _pullProgress() async {
    final uid = _auth.userId;
    if (uid == null) return;
    // An unsent / parked local position is newer than the server's.
    if (_sync.pendingValues(progressTable, 'user_id').isNotEmpty ||
        _sync.isParked(progressTable, 'user_id', uid) ||
        _sync.isParked(progressTable, 'user_id', '')) {
      return;
    }
    try {
      final row = await _client.from(progressTable).select().eq('user_id', uid).maybeSingle();
      // No row on the server: keep whatever the device has.
      if (row == null) return;
      await _store.put(progressTable, QuranProgress.cacheKey, QuranProgress.fromJson(row).toJson());
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  Future<void> _pullHifz() async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = _store.keys(hifzTable).toList();
    try {
      final rows = await _client.from(hifzTable).select().eq('user_id', uid);
      final merge = mergeServerSlice(
        server: {for (final r in rows) r['week_start'] as String: HifzWeek.fromJson(r).toJson()},
        cachedBefore: cachedBefore,
        pending: {
          ..._sync.pendingValues(hifzTable, 'week_start'),
          for (final k in cachedBefore)
            if (_sync.isParked(hifzTable, 'week_start', k)) k,
        },
      );
      await _store.putAll(hifzTable, merge.put);
      for (final k in merge.delete) {
        await _store.delete(hifzTable, k);
      }
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  @override
  Future<void> saveProgress(QuranProgress progress) async {
    final row = progress.copyWith(userId: userId).toJson();
    await _store.put(progressTable, QuranProgress.cacheKey, row);
    await _sync.upsert(progressTable, row, onConflict: 'user_id', requiresColumn: 'current_page');
  }

  @override
  Future<void> saveHifzWeek(HifzWeek week) async {
    final row = week.copyWith(userId: userId).toJson();
    await _store.put(hifzTable, Dates.key(week.weekStart), row);
    await _sync.upsert(hifzTable, row, onConflict: 'user_id,week_start', requiresColumn: 'surah');
  }
}
