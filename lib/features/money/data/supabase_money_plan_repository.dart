import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/money_plan_repository.dart';
import '../domain/receivable.dart';
import '../domain/recurring_expense.dart';

/// Offline-first receivables + subscriptions.
///
/// Both tables come with migration 20261207000300. Every op is tagged
/// `requiresColumn: 'id'`: on a server without the table, PostgREST answers
/// "table not found" (PGRST205), which the SyncQueue treats like a missing
/// column and parks the op (newest per row wins) instead of dead-lettering
/// it. Once the migration is applied, the next app start replays them.
class SupabaseMoneyPlanRepository implements MoneyPlanRepository {
  SupabaseMoneyPlanRepository(
    this._client,
    this._store,
    this._sync,
    this._auth,
  );

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;

  static const receivablesTable = 'receivables';
  static const recurringTable = 'recurring_expenses';
  static const _tag = 'id';

  @override
  late final Stream<void> changes = _store.watch(const [
    receivablesTable,
    recurringTable,
  ]);

  @override
  String get userId => _auth.userId ?? '';

  @override
  List<Receivable> cachedReceivables() =>
      _store.values(receivablesTable).map(Receivable.fromJson).toList();

  @override
  List<RecurringExpense> cachedRecurring() =>
      _store.values(recurringTable).map(RecurringExpense.fromJson).toList();

  @override
  Future<void> refresh() async {
    await _pull(receivablesTable, (r) => Receivable.fromJson(r).toJson());
    await _pull(recurringTable, (r) => RecurringExpense.fromJson(r).toJson());
  }

  /// Whole-table pull: the server is the truth except rows with an unsent
  /// or parked local write.
  Future<void> _pull(
    String table,
    Map<String, dynamic> Function(Map<String, dynamic>) normalize,
  ) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = _store.keys(table).toList();
    try {
      final rows = await _client.from(table).select().eq('user_id', uid);
      final merge = mergeServerSlice(
        server: {for (final r in rows) r['id'] as String: normalize(r)},
        cachedBefore: cachedBefore,
        pending: {
          ..._sync.pendingValues(table, 'id'),
          for (final id in cachedBefore)
            if (_sync.isParked(table, 'id', id)) id,
        },
      );
      await _store.putAll(table, merge.put);
      for (final id in merge.delete) {
        await _store.delete(table, id);
      }
    } catch (_) {
      // Offline, or the table does not exist yet: keep the cache.
    }
  }

  Future<void> _save(String table, String id, Map<String, dynamic> row) async {
    // An empty user_id (written before the session was restored) is filled
    // in by the SyncQueue when it sends.
    await _store.put(table, id, row);
    await _sync.upsert(table, row, onConflict: 'id', requiresColumn: _tag);
  }

  Future<void> _delete(String table, String id) async {
    await _store.delete(table, id);
    await _sync.delete(table, {'id': id}, requiresColumn: _tag);
  }

  @override
  Future<void> saveReceivable(Receivable receivable) =>
      _save(receivablesTable, receivable.id, receivable.toJson());

  @override
  Future<void> deleteReceivable(String id) => _delete(receivablesTable, id);

  @override
  Future<void> saveRecurring(RecurringExpense recurring) =>
      _save(recurringTable, recurring.id, recurring.toJson());

  @override
  Future<void> deleteRecurring(String id) => _delete(recurringTable, id);
}
