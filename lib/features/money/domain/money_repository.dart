import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';

/// Read expenses (written by Today) and read/write income.
/// All ranges are inclusive local dates.
abstract interface class MoneyRepository {
  String get userId;

  /// USD → EGP rate from the profile, or null when not set.
  double? get usdEgpRate;

  /// Fires after the cached expenses, income or profile (rate) change:
  /// a local write anywhere in the app, a server pull, undo, sign-out wipe.
  /// Bursty: debounce before re-reading.
  Stream<void> get changes;

  List<Expense> cachedExpenses(DateTime from, DateTime to);

  /// Pulls the range from Supabase, merges it into the cache and returns the
  /// cached range. Falls back to the cache when offline.
  Future<List<Expense>> refreshExpenses(DateTime from, DateTime to);

  List<Income> cachedIncome(DateTime from, DateTime to);

  Future<List<Income>> refreshIncome(DateTime from, DateTime to);

  /// Optimistic: cache now, server write queued.
  Future<void> addIncome(Income income);

  Future<void> deleteIncome(String id);

  /// Optimistic delete of an expense (the Money list's swipe).
  Future<void> deleteExpense(String id);

  /// Puts an expense back (undo after [deleteExpense]).
  Future<void> restoreExpense(Expense expense);

  /// Adds or edits an expense (a confirmed subscription, the "مصروف شغل"
  /// toggle). [wasWork]: the cached copy was a work expense before.
  Future<void> saveExpense(Expense expense, {bool wasWork = false});

  /// Records (or with null clears) how [income] was split (J4). Writes the
  /// whole row; the `allocation` column is synced in its own parked op.
  Future<void> setAllocation(Income income, Map<String, double>? allocation);
}
