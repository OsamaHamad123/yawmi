import '../../../core/models/money_enums.dart';
import '../../../core/storage/local_store.dart';

/// Monthly category limits (EGP), stored on the device only.
///
/// Deliberately local for now: a `budgets` table needs a new migration
/// (UX §4.8.2), and limits are a personal plan, not shared data. Stored in
/// the LocalStore `settings` box, so they are reset on sign-out like the
/// other device settings.
class BudgetLimitsStore {
  BudgetLimitsStore(this._store);

  final LocalStore _store;

  static const _box = 'settings';
  static const key = 'money.limits';

  Map<ExpenseCategory, double> read() {
    final raw = _store.get(_box, key);
    if (raw == null) return const {};
    final byName = ExpenseCategory.values.asNameMap();
    return {
      for (final e in raw.entries)
        if (byName[e.key] != null && e.value is num && (e.value as num) > 0)
          byName[e.key]!: (e.value as num).toDouble(),
    };
  }

  /// Replaces all limits; zero / negative values are dropped (= no limit).
  Future<void> write(Map<ExpenseCategory, double> limits) => _store.put(_box, key, {
        for (final e in limits.entries)
          if (e.value > 0) e.key.name: e.value,
      });
}
