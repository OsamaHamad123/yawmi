import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/money_repository.dart';

class SupabaseMoneyRepository implements MoneyRepository {
  SupabaseMoneyRepository(this._client, this._store, this._sync, this._auth, this._profile);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  final ProfileRepository _profile;

  static const _expenses = 'expenses';
  static const _income = 'income';

  @override
  String get userId => _auth.userId ?? '';

  @override
  double? get usdEgpRate => _profile.current().usdEgpRate;

  static bool _inRange(DateTime d, DateTime from, DateTime to) =>
      !d.isBefore(Dates.dateOnly(from)) && !d.isAfter(Dates.dateOnly(to));

  @override
  List<Expense> cachedExpenses(DateTime from, DateTime to) => _store
      .values(_expenses)
      .map(Expense.fromJson)
      .where((e) => _inRange(e.date, from, to))
      .toList();

  @override
  List<Income> cachedIncome(DateTime from, DateTime to) => _store
      .values(_income)
      .map(Income.fromJson)
      .where((i) => _inRange(i.date, from, to))
      .toList();

  @override
  Future<List<Expense>> refreshExpenses(DateTime from, DateTime to) async {
    await _pull(_expenses, from, to, (r) => Expense.fromJson(r).toJson());
    return cachedExpenses(from, to);
  }

  @override
  Future<List<Income>> refreshIncome(DateTime from, DateTime to) async {
    await _pull(_income, from, to, (r) => Income.fromJson(r).toJson());
    return cachedIncome(from, to);
  }

  /// Merge (not replace): rows added offline and still waiting in the
  /// SyncQueue must not disappear just because the server hasn't seen them.
  /// [normalize] round-trips each row through its model so the cache always
  /// holds exactly the model's JSON shape (same as optimistic local writes).
  Future<void> _pull(
    String table,
    DateTime from,
    DateTime to,
    Map<String, dynamic> Function(Map<String, dynamic>) normalize,
  ) async {
    try {
      final rows = await _client
          .from(table)
          .select()
          .eq('user_id', userId)
          .gte('date', Dates.key(from))
          .lte('date', Dates.key(to));
      final pending = _pendingIds(table);
      await _store.putAll(table, {
        for (final r in rows)
          // Skip rows with an unsent local write/delete: the local copy wins.
          if (!pending.contains(r['id'])) r['id'] as String: normalize(r),
      });
    } catch (_) {
      // Offline: the cache is the source of truth until next refresh.
    }
  }

  /// Ids in [table] that still have an upsert or delete in the SyncQueue.
  Set<String> _pendingIds(String table) => {
        for (final op in _store.values('sync_queue'))
          if (op['table'] == table)
            ?((op['row'] ?? op['match']) as Map?)?['id'] as String?,
      };

  @override
  Future<void> addIncome(Income income) async {
    await _store.put(_income, income.id, income.toJson());
    await _sync.upsert(_income, income.toJson(), onConflict: 'id');
  }

  @override
  Future<void> deleteIncome(String id) async {
    await _store.delete(_income, id);
    await _sync.delete(_income, {'id': id});
  }
}
