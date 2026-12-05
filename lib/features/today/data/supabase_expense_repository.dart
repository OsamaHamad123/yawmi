import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/expense.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/expense_writes.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/expense_repository.dart';
import 'local_write_tracker.dart';

class SupabaseExpenseRepository implements ExpenseRepository {
  SupabaseExpenseRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  final _writes = LocalWriteTracker();

  static const _box = 'expenses';
  static const _table = 'expenses';

  /// May be '' before the session is restored; the SyncQueue fills it in.
  String get _uid => _auth.userId ?? '';

  @override
  List<Expense> cachedForDate(DateTime date) {
    final key = Dates.key(date);
    return _store
        .values(_box)
        .where((json) => json['date'] == key)
        .map(Expense.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Expense>> fetchForDate(DateTime date) async {
    final key = Dates.key(date);
    final uid = _auth.userId;
    if (uid == null) return cachedForDate(date);
    final startedAt = _writes.mark();
    final cachedBefore = [for (final e in cachedForDate(date)) e.id];
    try {
      await _sync.flush();
      final rows = await _client.from(_table).select().eq('user_id', uid).eq('date', key);
      if (_writes.writtenSince(key, startedAt)) return cachedForDate(date);
      // The server is the truth for this date, except rows with an unsent
      // local add/delete (the server copy would undo them).
      final merge = mergeServerSlice(
        // fromServer: keeps a local `is_work` the server can't hold yet.
        server: {
          for (final r in rows)
            r['id'] as String: Expense.fromServer(
              r,
              cached: _store.get(_box, r['id'] as String),
              keepLocalWork: _sync.isParked(_table, 'id', r['id'] as String),
            ).toJson(),
        },
        cachedBefore: cachedBefore,
        pending: _sync.pendingValues(_table, 'id'),
      );
      await _store.putAll(_box, merge.put);
      for (final id in merge.delete) {
        await _store.delete(_box, id);
      }
      return cachedForDate(date);
    } catch (_) {
      return cachedForDate(date);
    }
  }

  @override
  Future<void> add(Expense expense) async {
    _writes.touched(Dates.key(expense.date));
    final e = expense.copyWith(
      userId: expense.userId.isEmpty ? _uid : expense.userId,
    );
    await _store.put(_box, e.id, e.toJson());
    // Never sends `is_work` in the main op (see enqueueExpenseUpsert).
    await enqueueExpenseUpsert(_sync, e);
  }

  @override
  Future<void> delete(String id) async {
    final json = _store.get(_box, id);
    if (json != null) _writes.touched(json['date'] as String);
    await _store.delete(_box, id);
    await _sync.delete(_table, {'id': id});
  }

  @override
  Future<void> restore(Expense expense) => add(expense);
}
