import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';
import 'money_enums.dart';

part 'income.freezed.dart';
part 'income.g.dart';

/// One row of `income`. Client-generated uuid id.
/// Cache: LocalStore box `income`, key = id.
@freezed
abstract class Income with _$Income {
  const factory Income({
    required String id,
    required String userId,
    @DateOnlyConverter() required DateTime date,
    @UtcDateTimeConverter() required DateTime createdAt,
    required double amount,
    @Default(Currency.usd) Currency currency,
    required IncomeSource source,
    String? note,
  }) = _Income;

  factory Income.fromJson(Map<String, dynamic> json) => _$IncomeFromJson(json);
}
