import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';

part 'recurring_expense.freezed.dart';
part 'recurring_expense.g.dart';

/// A fixed monthly expense / subscription (J7): one row of
/// `recurring_expenses`. Never logged silently: from [dayOfMonth] on, Money
/// asks, and one tap logs it (see DueSubscriptions).
/// Cache: LocalStore box `recurring_expenses`, key = id.
@freezed
abstract class RecurringExpense with _$RecurringExpense {
  const factory RecurringExpense({
    required String id,
    required String userId,
    required String name,
    required double amount,
    @Default(Currency.egp) Currency currency,
    @Default(ExpenseCategory.subs) ExpenseCategory category,

    /// 1..31; in a shorter month it is due on the last day.
    required int dayOfMonth,

    /// The logged expense is a work expense (J6), e.g. Claude.
    @Default(false) bool isWork,

    /// First day of the last month it was logged (or skipped) for.
    @DateOnlyConverter() DateTime? lastLoggedMonth,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _RecurringExpense;

  factory RecurringExpense.fromJson(Map<String, dynamic> json) =>
      _$RecurringExpenseFromJson(json);
}
