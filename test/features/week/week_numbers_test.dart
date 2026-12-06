import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/week/domain/week_numbers.dart';

void main() {
  test('received in USD, outreach summed, days up by 09:00', () {
    final d = DateTime(2026, 12, 6);
    Income inc(double amount, Currency c) => Income(
      id: '$amount',
      userId: 'u',
      date: d,
      amount: amount,
      currency: c,
      source: IncomeSource.hourly,
      createdAt: d,
    );
    final n = WeekNumbers.of(
      income: [inc(100, Currency.usd), inc(1000, Currency.egp)],
      usdEgpRate: 50,
      days: [
        DayLog(userId: 'u', date: d, outreach: 2, wakeAt: '08:45:00'),
        DayLog(userId: 'u', date: d.add(const Duration(days: 1)), outreach: 3, wakeAt: '09:00:00'),
        DayLog(userId: 'u', date: d.add(const Duration(days: 2)), wakeAt: '09:01:00'),
        DayLog(userId: 'u', date: d.add(const Duration(days: 3))),
      ],
    );
    expect(n.receivedUsd, 120);
    expect(n.outreach, 5);
    expect(n.wokeByNine, 2);
  });
}
