import 'package:equatable/equatable.dart';

import '../domain/receivable.dart';
import '../domain/recurring_expense.dart';

/// Receivables (J5) + monthly subscriptions (J7) on the Money screen.
class MoneyPlanState extends Equatable {
  const MoneyPlanState({
    this.loaded = false,
    this.receivables = const [],
    this.recurring = const [],
    this.due = const [],
  });

  final bool loaded;

  /// Open receivables, soonest expected first (no date last).
  final List<Receivable> receivables;

  /// All subscriptions, by day of month.
  final List<RecurringExpense> recurring;

  /// Subscriptions to confirm now ("اشتراك مستحق").
  final List<RecurringExpense> due;

  @override
  List<Object?> get props => [loaded, receivables, recurring, due];
}
