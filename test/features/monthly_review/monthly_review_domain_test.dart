import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/monthly_review/domain/month_numbers.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review_schedule.dart';
import 'package:yawmi/features/stats/domain/sleep_target.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

final start = DateTime(2026, 12, 6);

Expense expense(
  DateTime d,
  double amount, {
  Currency currency = Currency.egp,
  ExpenseCategory category = ExpenseCategory.food,
  bool work = false,
}) => Expense(
  id: '${d.day}-$amount',
  userId: 'u',
  date: d,
  createdAt: DateTime.utc(2026),
  amount: amount,
  currency: currency,
  category: category,
  isWork: work,
);

void main() {
  group('MonthlyReviewSchedule', () {
    test('last Friday of the month', () {
      expect(MonthlyReviewSchedule.lastFriday(DateTime(2026, 12)), DateTime(2026, 12, 25));
      expect(MonthlyReviewSchedule.lastFriday(DateTime(2027, 1, 15)), DateTime(2027, 1, 29));
      // A month that ends on a Friday.
      expect(MonthlyReviewSchedule.lastFriday(DateTime(2027, 4)), DateTime(2027, 4, 30));
    });

    test('window: last Friday to the month end', () {
      expect(MonthlyReviewSchedule.isInWindow(DateTime(2026, 12, 24)), isFalse);
      expect(MonthlyReviewSchedule.isInWindow(DateTime(2026, 12, 25)), isTrue);
      expect(MonthlyReviewSchedule.isInWindow(DateTime(2026, 12, 31)), isTrue);
      expect(MonthlyReviewSchedule.isInWindow(DateTime(2027)), isFalse);
    });

    test('default month: this one in the window, else the previous', () {
      expect(
        MonthlyReviewSchedule.defaultMonth(DateTime(2026, 12, 26), programStart: start),
        DateTime(2026, 12),
      );
      expect(
        MonthlyReviewSchedule.defaultMonth(DateTime(2027, 1, 10), programStart: start),
        DateTime(2026, 12),
      );
      // Before the program, the previous month is not offered.
      expect(
        MonthlyReviewSchedule.defaultMonth(DateTime(2026, 12, 10), programStart: start),
        DateTime(2026, 12),
      );
      expect(MonthlyReviewSchedule.choices(DateTime(2026, 12, 10), programStart: start), [
        DateTime(2026, 12),
      ]);
      expect(MonthlyReviewSchedule.choices(DateTime(2027, 1, 3), programStart: start), [
        DateTime(2026, 12),
        DateTime(2027),
      ]);
    });
  });

  group('MonthNumbers', () {
    test('counts only program days up to today; on time = done minus late', () {
      final n = MonthNumbers.of(
        month: DateTime(2026, 12),
        today: DateTime(2026, 12, 10),
        programStart: start,
        days: [
          // Before the program: ignored.
          DayLog(userId: 'u', date: DateTime(2026, 12, 5), fajr: true, quranPages: 9),
          DayLog(
            userId: 'u',
            date: DateTime(2026, 12, 6),
            fajr: true,
            dhuhr: true,
            asr: true,
            maghrib: true,
            isha: true,
            latePrayers: const ['asr'],
            quranPages: 4,
            gym: true,
            sleepAt: '23:20',
          ),
          DayLog(userId: 'u', date: DateTime(2026, 12, 7), dhuhr: true, sleepAt: '01:00'),
          // Future: ignored.
          DayLog(userId: 'u', date: DateTime(2026, 12, 11), fajr: true),
        ],
        expenses: [
          expense(DateTime(2026, 12, 6), 100),
          expense(DateTime(2026, 12, 6), 50, category: ExpenseCategory.coffee),
          expense(DateTime(2026, 12, 8), 300, work: true),
        ],
        wins: [
          WinEntry(
            id: 'w',
            userId: 'u',
            weekStart: start,
            text: 'x',
            createdAt: DateTime.utc(2026),
          ),
        ],
      );
      expect(n.daysCounted, 5); // 6..10
      expect(n.prayersPossible, 25);
      expect(n.prayersDone, 6);
      expect(n.prayersOnTime, 5);
      expect(n.fajrDays, 1);
      expect(n.quranPages, 4);
      expect(n.quranDays, 1);
      expect(n.gymDays, 1);
      expect(n.gymTarget, 2); // 5/7 * 3
      expect(n.sleepNights, 2);
      expect(n.sleepOnTarget, 1); // 23:20 is in the +30 band, 01:00 is not
      expect(n.moneyDays, 2); // the work expense day counts as logging
      expect(n.spendEgp, 150); // work expense left out
      expect(n.wins, 1);
      expect(n.isEmpty, isFalse);
    });

    test('a past month counts all its days; USD without a rate has no EGP total', () {
      final n = MonthNumbers.of(
        month: DateTime(2027, 1, 20),
        today: DateTime(2027, 3),
        programStart: start,
        days: const [],
        expenses: [expense(DateTime(2027, 1, 3), 10, currency: Currency.usd)],
      );
      expect(n.month, DateTime(2027));
      expect(n.daysCounted, 31);
      expect(n.spendEgp, isNull);
      expect(n.spend.usd, 10);
      final withRate = MonthNumbers.of(
        month: DateTime(2027),
        today: DateTime(2027, 3),
        days: const [],
        expenses: [expense(DateTime(2027, 1, 3), 10, currency: Currency.usd)],
        rate: 50,
      );
      expect(withRate.spendEgp, 500);
    });

    test('nothing logged = empty', () {
      final n = MonthNumbers.of(month: DateTime(2026, 12), today: DateTime(2026, 12, 10), days: []);
      expect(n.isEmpty, isTrue);
    });
  });

  group('MonthlyReview', () {
    test('json uses the server columns and round-trips', () {
      final r = MonthlyReview(
        userId: 'u',
        month: DateTime(2026, 12),
        ratings: const {'religion': 7, 'health': 5},
        best: 'الفجر',
        oneChange: 'نوم أبكر',
      );
      final json = r.toJson();
      expect(json['month'], '2026-12-01');
      expect(json['one_change'], 'نوم أبكر');
      expect(json['ratings'], {'religion': 7, 'health': 5});
      expect(MonthlyReview.fromJson(json), r);
      expect(r.averageRating, 6);
      expect(MonthlyReview(userId: 'u', month: DateTime(2026, 12)).isEmpty, isTrue);
    });
  });

  group('SleepTarget', () {
    test('night axis with a 30 minute grace', () {
      const t = SleepTarget(23 * 60);
      expect(t.onTarget(null), isNull);
      expect(t.onTarget('22:10'), isTrue);
      expect(t.onTarget('23:30'), isTrue);
      expect(t.onTarget('23:31'), isFalse);
      expect(t.onTarget('00:30'), isFalse);
      const late = SleepTarget(60); // 01:00
      expect(late.onTarget('01:20'), isTrue);
      expect(late.onTarget('23:50'), isTrue);
      expect(late.onTarget('02:00'), isFalse);
    });
  });
}
