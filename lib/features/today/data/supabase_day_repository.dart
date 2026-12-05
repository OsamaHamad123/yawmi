import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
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

  /// May be '' before the session is restored; the SyncQueue fills in the
  /// real user id at send time, so such writes are not lost.
  String get _uid => _auth.userId ?? '';

  @override
  DayLog cachedDay(DateTime date) {
    final json = _store.get(_box, Dates.key(date));
    return json == null ? DayLog.empty(_uid, date) : DayLog.fromJson(json);
  }

  @override
  Future<DayLog> fetchDay(DateTime date) async {
    final key = Dates.key(date);
    final uid = _auth.userId;
    if (uid == null) return cachedDay(date);
    final startedAt = _writes.mark();
    try {
      // Push our own pending edits first. Only THIS day's unsent edit makes
      // the server copy stale; an op stuck on another row must not freeze
      // every refresh in the app.
      await _sync.flush();
      if (_sync.isPending(_table, 'date', key)) return cachedDay(date);
      final row = await _client
          .from(_table)
          .select()
          .eq('user_id', uid)
          .eq('date', key)
          .maybeSingle();
      if (_writes.writtenSince(key, startedAt) || _sync.isPending(_table, 'date', key)) {
        return cachedDay(date);
      }
      if (row == null) {
        // Nothing pending and no row on the server: deleted elsewhere.
        await _store.delete(_box, key);
        return cachedDay(date);
      }
      // Keeps local values of gated columns (late_prayers, main_task, ...)
      // when the server has no such column yet, or when our write of it is
      // parked waiting for the migration.
      final day = DayLog.fromServer(
        row,
        cached: _store.get(_box, key),
        keepLocal: {
          for (final c in DayLog.gatedColumns)
            if (_sync.isParked(_table, 'date', key, requiresColumn: c)) c,
        },
      );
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
    final previous = _store.get(_box, key);
    final row = day.copyWith(userId: day.userId.isEmpty ? _uid : day.userId).toJson();
    await _store.put(_box, key, row);
    // Field-level patch: only the columns this tap changed (+ the keys).
    // A full-row upsert would overwrite what another device / Claude wrote
    // to the other columns since our cache was filled. PostgREST's upsert
    // only updates the columns present in the payload.
    // A row cached before a gated column existed has no key for it; the
    // default value that shows up as a "change" is skipped below.
    final changes = changedColumns(previous, row)
      ..remove('user_id')
      ..remove('date');
    // Gated columns (late_prayers, english_checks, main_task, main_task_done,
    // energy, tarawih) each travel alone: until their migration is applied the server
    // rejects them as unknown columns, and that must not dead-letter the
    // prayer/quran/... columns. The queue parks such an op and retries it.
    final gated = {
      for (final c in DayLog.gatedColumns)
        if (changes.containsKey(c)) c: changes.remove(c),
    };
    final keys = {'user_id': row['user_id'], 'date': key};
    // A brand-new row is still created even if only a gated column changed.
    if (changes.isNotEmpty || previous == null) {
      await _sync.upsert(_table, {...keys, ...changes}, onConflict: 'user_id,date');
    }
    for (final MapEntry(key: column, :value) in gated.entries) {
      // A default value (no late marks, no task, ...) where the old cache had
      // no such key (new row, or a row cached before the column existed) is
      // not an edit: sending it could wipe what another device wrote.
      final hadKey = previous?.containsKey(column) ?? false;
      if (!hadKey && _isDefault(value)) continue;
      await _upsertGated(keys, column, value);
    }
  }

  static bool _isDefault(Object? v) => v == null || v == false || (v is List && v.isEmpty);

  Future<void> _upsertGated(Map<String, dynamic> keys, String column, Object? value) =>
      _sync.upsert(
        _table,
        {...keys, column: value},
        onConflict: 'user_id,date',
        requiresColumn: column,
      );

  @override
  Future<int> migrateLegacyLateMarks() async {
    var migrated = 0;
    final legacy = _store
        .keys(_legacyBox)
        .where((k) => k.startsWith(_legacyPrefix))
        .toList();
    for (final storeKey in legacy) {
      final dateKey = storeKey.substring(_legacyPrefix.length);
      final raw = _store.get(_legacyBox, storeKey)?['late'];
      final names = raw is List ? raw.map((e) => e.toString()).toSet() : <String>{};
      final date = DateTime.tryParse(dateKey);
      if (date != null && names.isNotEmpty) {
        final cached = _store.get(_box, dateKey);
        if (cached != null) {
          final day = DayLog.fromJson(cached);
          final merged = DayLog.normalizeLate({...day.latePrayers, ...names});
          // Already folded (a crash before the key was deleted): no-op.
          await saveDay(day.copyWith(latePrayers: merged));
        } else {
          // Not cached (rare): send it, leave the cache to the next pull.
          await _upsertGated(
            {'user_id': _uid, 'date': dateKey},
            DayLog.lateColumn,
            DayLog.normalizeLate(names),
          );
        }
        migrated++;
      }
      await _store.delete(_legacyBox, storeKey);
    }
    return migrated;
  }

  // v2.0 kept late marks device-only: settings box, `today.late.<date>`,
  // value `{"late": ["fajr", ...]}`. Folded into the row on load.
  static const _legacyBox = 'settings';
  static const _legacyPrefix = 'today.late.';
}
