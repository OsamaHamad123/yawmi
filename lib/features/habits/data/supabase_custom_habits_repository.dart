import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/custom_habit.dart';
import '../domain/custom_habits_repository.dart';

/// Offline-first custom habits (B12).
///
/// Both tables come with migration 20261208000300. Every op is tagged
/// `requiresColumn`: while the server answers "table not found" (PGRST205)
/// the SyncQueue parks it instead of dead-lettering it, and replays it
/// after the migration lands. Same pattern as SupabaseMoneyPlanRepository.
///
/// Schedule + counts (migration 20261210000200, maybe not applied yet):
/// `habits.weekdays/target` and `habit_checks.count` travel in their own
/// op tagged with that column, after the base op (like DayLog's gated
/// columns). The base row keeps the old meaning ("row = done"), so a
/// server without the migration never shows a half-done count as done.
class SupabaseCustomHabitsRepository implements CustomHabitsRepository {
  SupabaseCustomHabitsRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const habitsTable = 'habits';
  static const checksTable = 'habit_checks';
  static const _checksConflict = 'user_id,habit_id,date';
  static const countColumn = 'count';

  @override
  late final Stream<void> changes = _store.watch(const [habitsTable, checksTable]);

  @override
  String get userId => _auth.userId ?? '';

  @override
  List<CustomHabit> cachedHabits() =>
      _store.values(habitsTable).map(CustomHabit.fromJson).toList()..sort((a, b) {
        final bySort = a.sort.compareTo(b.sort);
        return bySort != 0 ? bySort : a.createdAt.compareTo(b.createdAt);
      });

  @override
  List<HabitCheck> cachedChecks() => _store.values(checksTable).map(HabitCheck.fromJson).toList();

  @override
  Future<void> refresh() async {
    final uid = _auth.userId;
    if (uid == null) return;
    try {
      await _pullHabits(uid);
      await _pullChecks(uid);
    } catch (_) {
      // Offline, or the tables don't exist yet: keep the cache.
    }
  }

  Future<void> _pullHabits(String uid) async {
    final cachedBefore = _store.keys(habitsTable).toList();
    final rows = await _client.from(habitsTable).select().eq('user_id', uid);
    final merge = mergeServerSlice(
      server: {
        for (final r in rows)
          r['id'] as String: CustomHabit.fromJson(
            keepGated(r, _store.get(habitsTable, r['id'] as String), CustomHabit.gatedColumns),
          ).toJson(),
      },
      cachedBefore: cachedBefore,
      pending: {
        ..._sync.pendingValues(habitsTable, 'id'),
        for (final id in cachedBefore)
          if (_sync.isParked(habitsTable, 'id', id)) id,
      },
    );
    await _apply(habitsTable, merge);
  }

  Future<void> _pullChecks(String uid) async {
    final cachedBefore = _store.keys(checksTable).toList();
    final rows = await _client.from(checksTable).select().eq('user_id', uid);
    final server = <String, Map<String, dynamic>>{
      for (final r in rows)
        if (HabitCheck.fromJson(r) case final c)
          c.cacheKey: HabitCheck.fromJson(
            keepGated(r, _store.get(checksTable, c.cacheKey), const [countColumn]),
          ).toJson(),
    };
    // A check's key is (habit, date); the queue can only tell us one column
    // at a time, so a date with any unsent check write keeps all its rows
    // local (conservative, the next pull fixes it).
    final pendingDates = _sync.pendingValues(checksTable, 'date');
    bool pending(String key) {
      final date = key.split('|').last;
      return pendingDates.contains(date) || _sync.isParked(checksTable, 'date', date);
    }

    final merge = mergeServerSlice(
      server: server,
      cachedBefore: cachedBefore,
      pending: {
        for (final k in {...server.keys, ...cachedBefore})
          if (pending(k)) k,
      },
    );
    await _apply(checksTable, merge);
  }

  /// Before migration 20261210000200 the server row has no [columns]: keep
  /// the cached values instead of wiping them.
  @visibleForTesting
  static Map<String, dynamic> keepGated(
    Map<String, dynamic> server,
    Map<String, dynamic>? cached,
    List<String> columns,
  ) {
    if (cached == null) return server;
    return {
      ...server,
      for (final c in columns)
        if (!server.containsKey(c) && cached.containsKey(c)) c: cached[c],
    };
  }

  Future<void> _apply(String table, CacheMerge merge) async {
    await _store.putAll(table, merge.put);
    for (final key in merge.delete) {
      await _store.delete(table, key);
    }
  }

  @override
  Future<void> saveHabit(CustomHabit habit) async {
    final previous = switch (_store.get(habitsTable, habit.id)) {
      final json? => CustomHabit.fromJson(json),
      null => null,
    };
    final row = habit.toJson();
    await _store.put(habitsTable, habit.id, row);
    // An empty user_id (written before the session was restored) is filled
    // in by the SyncQueue when it sends.
    final base = {...row}..removeWhere((k, _) => CustomHabit.gatedColumns.contains(k));
    await _sync.upsert(habitsTable, base, onConflict: 'id', requiresColumn: 'id');
    // The schedule rides in a second op with the FULL row: a partial insert
    // would trip `title not null` even when it is really an update. Sent
    // only when there is a schedule (or one to clear), so a plain yes/no
    // habit never waits on the migration.
    if (habit.hasSchedule || (previous?.hasSchedule ?? false)) {
      await _sync.upsert(habitsTable, row, onConflict: 'id', requiresColumn: 'weekdays');
    }
  }

  @override
  Future<void> setDone(String habitId, DateTime date, {required bool done}) async {
    final key = HabitCheck.keyOf(habitId, date);
    if (done) {
      final row = HabitCheck(userId: userId, habitId: habitId, date: Dates.dateOnly(date)).toJson();
      await _store.put(checksTable, key, row);
      await _sync.upsert(
        checksTable,
        {...row}..remove(countColumn),
        onConflict: _checksConflict,
        requiresColumn: 'habit_id',
      );
    } else {
      await _store.delete(checksTable, key);
      // Match columns in the on_conflict order (habit_id, date): the
      // SyncQueue builds a parked delete's key from them.
      await _deleteCheck(habitId, date);
    }
  }

  @override
  Future<void> setCount(String habitId, DateTime date, int count, {required int target}) async {
    final key = HabitCheck.keyOf(habitId, date);
    if (count <= 0) {
      await _store.delete(checksTable, key);
      return _deleteCheck(habitId, date);
    }
    final value = count.clamp(1, CustomHabit.maxTarget);
    final check = HabitCheck(
      userId: userId,
      habitId: habitId,
      date: Dates.dateOnly(date),
      count: value,
    );
    await _store.put(checksTable, key, check.toJson());
    final base = {'user_id': userId, 'habit_id': habitId, 'date': Dates.key(date)};
    // Base row = "done" in the old meaning: only once the target is met.
    // Below it, a delete first (it also drops a parked count op of this
    // row, the new one below replaces it).
    if (value >= target) {
      await _sync.upsert(
        checksTable,
        base,
        onConflict: _checksConflict,
        requiresColumn: 'habit_id',
      );
    } else {
      await _deleteCheck(habitId, date);
    }
    await _sync.upsert(
      checksTable,
      {...base, countColumn: value},
      onConflict: _checksConflict,
      requiresColumn: countColumn,
    );
  }

  // Match columns in the on_conflict order (habit_id, date): the SyncQueue
  // builds a parked delete's key from them.
  Future<void> _deleteCheck(String habitId, DateTime date) => _sync.delete(checksTable, {
    'habit_id': habitId,
    'date': Dates.key(date),
  }, requiresColumn: 'habit_id');
}
