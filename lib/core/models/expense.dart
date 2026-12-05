import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';
import 'money_enums.dart';

part 'expense.freezed.dart';
part 'expense.g.dart';

/// One row of `expenses`. The id is generated on the device (uuid v4) so the
/// row can be cached and shown before the server ever sees it.
/// Cache: LocalStore box `expenses`, key = id.
@freezed
abstract class Expense with _$Expense {
  const factory Expense({
    required String id,
    required String userId,
    @DateOnlyConverter() required DateTime date,
    @UtcDateTimeConverter() required DateTime createdAt,
    required double amount,
    @Default(Currency.egp) Currency currency,
    required ExpenseCategory category,
    String? note,
  }) = _Expense;

  factory Expense.fromJson(Map<String, dynamic> json) => _$ExpenseFromJson(json);
}
