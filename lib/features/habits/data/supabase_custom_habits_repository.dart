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
/// Both tables come with migration 20261208000300 (not applied yet). Every
/// op is tagged `requiresColumn`: while the server answers "table not
/// found" (PGRST205) the SyncQueue parks it instead of dead-lettering it,
/// and replays it after the migration lands. Same pattern as
/// SupabaseMoneyPlanRepository.
class SupabaseCustomHabitsRepository implements CustomHabitsRepository {
  SupabaseCustomHabitsRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const habitsTable = 'habits';
  static const checksTable = 'habit_checks';
  static const _checksConflict = 'user_id,habit_id,date';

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
      server: {for (final r in rows) r['id'] as String: CustomHabit.fromJson(r).toJson()},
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
        if (HabitCheck.fromJson(r) case final c) c.cacheKey: c.toJson(),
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

  Future<void> _apply(String table, CacheMerge merge) async {
    await _store.putAll(table, merge.put);
    for (final key in merge.delete) {
      await _store.delete(table, key);
    }
  }

  @override
  Future<void> saveHabit(CustomHabit habit) async {
    final row = habit.toJson();
    await _store.put(habitsTable, habit.id, row);
    // An empty user_id (written before the session was restored) is filled
    // in by the SyncQueue when it sends.
    await _sync.upsert(habitsTable, row, onConflict: 'id', requiresColumn: 'id');
  }

  @override
  Future<void> setDone(String habitId, DateTime date, {required bool done}) async {
    final key = HabitCheck.keyOf(habitId, date);
    if (done) {
      final row = HabitCheck(userId: userId, habitId: habitId, date: Dates.dateOnly(date)).toJson();
      await _store.put(checksTable, key, row);
      await _sync.upsert(checksTable, row, onConflict: _checksConflict, requiresColumn: 'habit_id');
    } else {
      await _store.delete(checksTable, key);
      // Match columns in the on_conflict order (habit_id, date): the
      // SyncQueue builds a parked delete's key from them.
      await _sync.delete(checksTable, {
        'habit_id': habitId,
        'date': Dates.key(date),
      }, requiresColumn: 'habit_id');
    }
  }
}
