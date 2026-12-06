import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/domain/income_goal.dart';

Income _in(double amount, Currency currency) => Income(
  id: '$amount',
  userId: 'u',
  date: DateTime(2026, 12, 6),
  createdAt: DateTime(2026, 12, 6),
  amount: amount,
  currency: currency,
  source: IncomeSource.values.first,
);

void main() {
  test('dollars count as is, pounds through the rate', () {
    final income = [_in(500, Currency.usd), _in(5000, Currency.egp)];
    expect(IncomeGoal.earnedUsd(income, 50), 600);
  });

  test('without a rate, pound income is left out rather than guessed', () {
    expect(IncomeGoal.earnedUsd([_in(500, Currency.usd), _in(5000, Currency.egp)], null), 500);
  });
}
