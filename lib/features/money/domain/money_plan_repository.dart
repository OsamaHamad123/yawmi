import 'receivable.dart';
import 'recurring_expense.dart';

/// Receivables (J5) and monthly subscriptions (J7). Both are small lists,
/// cached whole on the device and pulled whole from the server.
abstract interface class MoneyPlanRepository {
  String get userId;

  /// Fires after the cached receivables or subscriptions change. Bursty.
  Stream<void> get changes;

  List<Receivable> cachedReceivables();

  List<RecurringExpense> cachedRecurring();

  /// Pulls both tables. Keeps the cache when offline or when the server
  /// does not have the tables yet (migration not applied).
  Future<void> refresh();

  /// Optimistic upsert (add or edit).
  Future<void> saveReceivable(Receivable receivable);

  Future<void> deleteReceivable(String id);

  Future<void> saveRecurring(RecurringExpense recurring);

  Future<void> deleteRecurring(String id);
}
