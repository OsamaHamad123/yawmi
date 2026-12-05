import 'package:equatable/equatable.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import '../domain/allocation.dart';
import '../domain/month_money.dart';

enum MoneyStatus { loading, ready }

class MoneyState extends Equatable {
  const MoneyState({
    this.status = MoneyStatus.loading,
    this.month,
    this.expenses = const [],
    this.income = const [],
    this.limits = const {},
    this.suggestedLimits = const {},
    this.allocation = AllocationSettings.defaults,
  });

  final MoneyStatus status;

  /// This calendar month: totals, categories with limits, runway.
  final MonthMoney? month;

  /// This month's expenses, newest first.
  final List<Expense> expenses;

  /// This month's income, newest first.
  final List<Income> income;

  /// Monthly limits per category (EGP), stored on the device.
  final Map<ExpenseCategory, double> limits;

  /// "اقترح لي": last month's spend − 10%, per category.
  final Map<ExpenseCategory, double> suggestedLimits;

  /// J4: how each income is split (device setting).
  final AllocationSettings allocation;

  @override
  List<Object?> get props => [
    status,
    month,
    expenses,
    income,
    limits,
    suggestedLimits,
    allocation,
  ];
}
