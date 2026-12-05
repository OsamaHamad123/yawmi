import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/comeback/domain/comeback.dart';

void main() {
  final today = DateTime(2026, 12, 20);

  group('lastLoggedBefore', () {
    test('touched days and expenses count; untouched rows and today do not', () {
      final last = ComebackDetector.lastLoggedBefore(
        days: [
          DayLog(userId: 'u', date: DateTime(2026, 12, 10), fajr: true),
          DayLog.empty('u', DateTime(2026, 12, 15)), // row exists, nothing logged
          DayLog(userId: 'u', date: today, quranPages: 1), // today: not "before"
        ],
        expenseDates: [DateTime(2026, 12, 12)],
        today: today,
      );
      expect(last, DateTime(2026, 12, 12));
    });

    test('never logged anything: null', () {
      expect(
        ComebackDetector.lastLoggedBefore(days: const [], expenseDates: const [], today: today),
        isNull,
      );
    });
  });

  group('offer', () {
    ComebackOffer? offer(DateTime? last, {String? answered, ComebackWeek? week}) =>
        ComebackDetector.offer(lastLoggedOn: last, today: today, answeredFor: answered, week: week);

    test('3 empty days in between earn the welcome, 2 do not', () {
      // Last log on the 16th: 17, 18, 19 empty → 3 quiet days.
      expect(
        offer(DateTime(2026, 12, 16)),
        ComebackOffer(lastLoggedOn: DateTime(2026, 12, 16), quietDays: 3),
      );
      expect(offer(DateTime(2026, 12, 17)), isNull);
      expect(offer(DateTime(2026, 12, 19)), isNull);
    });

    test('a new user (never logged) is not "back"', () {
      expect(offer(null), isNull);
    });

    test('answered once per gap; a later gap asks again', () {
      expect(offer(DateTime(2026, 12), answered: '2026-12-01'), isNull);
      expect(offer(DateTime(2026, 12, 10), answered: '2026-12-01'), isNotNull);
    });

    test('no offer while a comeback week runs', () {
      expect(offer(DateTime(2026, 12), week: ComebackWeek(DateTime(2026, 12, 18))), isNull);
      expect(offer(DateTime(2026, 12), week: ComebackWeek(DateTime(2026, 12))), isNotNull);
    });
  });

  group('ComebackWeek', () {
    final week = ComebackWeek(DateTime(2026, 12, 20));

    test('7 days from the start day, counting down', () {
      expect(week.isActive(DateTime(2026, 12, 19)), isFalse);
      expect(week.daysLeft(DateTime(2026, 12, 20)), 7);
      expect(week.daysLeft(DateTime(2026, 12, 26, 23)), 1);
      expect(week.isActive(DateTime(2026, 12, 27)), isFalse);
      expect(week.daysLeft(DateTime(2026, 12, 27)), 0);
    });

    test('half rounds up, keeps rest days at 0', () {
      expect(ComebackWeek.half(5), 3);
      expect(ComebackWeek.half(10), 5);
      expect(ComebackWeek.half(3), 2);
      expect(ComebackWeek.half(1), 1);
      expect(ComebackWeek.half(0), 0);
    });
  });
}
