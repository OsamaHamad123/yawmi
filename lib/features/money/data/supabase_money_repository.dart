import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/expense_writes.dart';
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
  late final Stream<void> changes = _store.watch(const [_expenses, _income, 'profile']);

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
  List<Income> cachedIncome(DateTime from, DateTime to) =>
      _store.values(_income).map(Income.fromJson).where((i) => _inRange(i.date, from, to)).toList();

  @override
  Future<List<Expense>> refreshExpenses(DateTime from, DateTime to) async {
    await _pull(
      _expenses,
      from,
      to,
      (r, cached, parked) =>
          Expense.fromServer(r, cached: cached, keepLocalWork: parked).toJson(),
    );
    return cachedExpenses(from, to);
  }

  @override
  Future<List<Income>> refreshIncome(DateTime from, DateTime to) async {
    await _pull(
      _income,
      from,
      to,
      (r, cached, parked) => Income.fromServer(
        r,
        cached: cached,
        keepLocalAllocation: parked,
      ).toJson(),
    );
    return cachedIncome(from, to);
  }

  /// The server is the truth for [from]..[to], except rows with an unsent
  /// local write/delete (the local copy wins). Rows deleted elsewhere
  /// (another device, Claude, SQL) now leave the cache too; this used to be
  /// merge-only, so such deletes never reached the Money totals.
  /// [normalize] round-trips each row through its model so the cache always
  /// holds exactly the model's JSON shape (same as optimistic local writes).
  /// It also gets the cached copy and whether the row has a parked op, so a
  /// column the server lacks (`is_work`, `allocation`) keeps its local value.
  Future<void> _pull(
    String table,
    DateTime from,
    DateTime to,
    Map<String, dynamic> Function(
      Map<String, dynamic> row,
      Map<String, dynamic>? cached,
      bool parked,
    )
    normalize,
  ) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final cachedBefore = [
      for (final e in _store.entries(table).entries)
        if (_inRange(Dates.parse(e.value['date'] as String), from, to)) e.key,
    ];
    try {
      final rows = await _client
          .from(table)
          .select()
          .eq('user_id', uid)
          .gte('date', Dates.key(from))
          .lte('date', Dates.key(to));
      final merge = mergeServerSlice(
        server: {
          for (final r in rows)
            r['id'] as String: normalize(
              r,
              _store.get(table, r['id'] as String),
              _sync.isParked(table, 'id', r['id'] as String),
            ),
        },
        cachedBefore: cachedBefore,
        pending: _sync.pendingValues(table, 'id'),
      );
      await _store.putAll(table, merge.put);
      for (final id in merge.delete) {
        await _store.delete(table, id);
      }
    } catch (_) {
      // Offline: the cache is the source of truth until next refresh.
    }
  }

  @override
  Future<void> addIncome(Income income) async {
    await _store.put(_income, income.id, income.toJson());
    // Never mixes `allocation` into the main op (an old server would reject
    // the whole row); see [setAllocation].
    await _sync.upsert(_income, income.toServerRow(), onConflict: 'id');
    if (income.allocation != null) await _queueAllocation(income);
  }

  @override
  Future<void> setAllocation(
    Income income,
    Map<String, double>? allocation,
  ) async {
    final next = income.copyWith(allocation: allocation);
    await _store.put(_income, next.id, next.toJson());
    await _queueAllocation(next);
  }

  /// Full row (the upsert may insert) + `allocation`, tagged so the queue
  /// parks it until migration 20261207000300 adds the column.
  Future<void> _queueAllocation(Income income) => _sync.upsert(
    _income,
    income.toJson(),
    onConflict: 'id',
    requiresColumn: Income.allocationColumn,
  );

  @override
  Future<void> deleteIncome(String id) async {
    await _store.delete(_income, id);
    await _sync.delete(_income, {'id': id});
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _store.delete(_expenses, id);
    await _sync.delete(_expenses, {'id': id});
  }

  @override
  Future<void> restoreExpense(Expense expense) => saveExpense(expense);

  @override
  Future<void> saveExpense(Expense expense, {bool wasWork = false}) async {
    final e = expense.userId.isEmpty
        ? expense.copyWith(userId: userId)
        : expense;
    await _store.put(_expenses, e.id, e.toJson());
    await enqueueExpenseUpsert(_sync, e, wasWork: wasWork);
  }
}
