import '../../../core/models/expense.dart';

/// Expenses of a single local date (Today's quick-expense card).
abstract interface class ExpenseRepository {
  /// Cached expenses for [date], newest first. Synchronous (fast first paint).
  List<Expense> cachedForDate(DateTime date);

  /// Pulls [date]'s rows from Supabase and merges them into the cache.
  Future<List<Expense>> fetchForDate(DateTime date);

  /// Caches + queues the insert.
  Future<void> add(Expense expense);

  /// Removes from cache + queues the delete.
  Future<void> delete(String id);

  /// Undo of [delete]: puts the same row (same id) back.
  Future<void> restore(Expense expense);
}
