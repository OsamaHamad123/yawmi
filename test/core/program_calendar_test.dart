import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/core/utils/dates.dart';

void main() {
  final cal = ProgramCalendar(DateTime(2026, 12, 6));

  group('ProgramCalendar', () {
    test('week 1 starts on program start (Sunday)', () {
      expect(cal.week(DateTime(2026, 12, 6)), 1);
      expect(cal.week(DateTime(2026, 12, 12)), 1);
      expect(cal.week(DateTime(2026, 12, 13)), 2);
    });

    test('before start is clamped to week 1 but rawWeek is <= 0', () {
      expect(cal.rawWeek(DateTime(2026, 12, 5)), 0);
      expect(cal.week(DateTime(2026, 12, 5)), 1);
      expect(cal.hasStarted(DateTime(2026, 12, 5)), isFalse);
    });

    test('phases', () {
      expect(ProgramCalendar.phaseForWeek(4), 1);
      expect(ProgramCalendar.phaseForWeek(5), 2);
      expect(ProgramCalendar.phaseForWeek(8), 2);
      expect(ProgramCalendar.phaseForWeek(9), 3);
    });

    test('month mapping after week 12', () {
      expect(ProgramCalendar.monthForWeek(12), isNull);
      expect(ProgramCalendar.monthForWeek(13), 4);
      expect(ProgramCalendar.monthForWeek(16), 4);
      expect(ProgramCalendar.monthForWeek(17), 5);
      expect(ProgramCalendar.monthForWeek(200), 12);
    });

    test('month edges: 12/13, 16/17, 44/45, 48/49+', () {
      expect(ProgramCalendar.monthForWeek(1), isNull);
      expect(ProgramCalendar.monthForWeek(44), 11);
      expect(ProgramCalendar.monthForWeek(45), 12);
      expect(ProgramCalendar.monthForWeek(48), 12);
      expect(ProgramCalendar.monthForWeek(49), 12);
      expect(ProgramCalendar.monthForWeek(53), 12);
    });

    test('month ↔ week round trip for every month', () {
      for (var m = ProgramCalendar.firstMonth; m <= ProgramCalendar.lastMonth; m++) {
        final first = ProgramCalendar.firstWeekOfMonth(m);
        final last = ProgramCalendar.lastWeekOfMonth(m);
        expect(last - first, 3);
        for (var w = first; w <= last; w++) {
          expect(ProgramCalendar.monthForWeek(w), m, reason: 'week $w');
        }
      }
      expect(ProgramCalendar.firstWeekOfMonth(4), 13);
      expect(ProgramCalendar.firstWeekOfMonth(5), 17);
      expect(ProgramCalendar.lastWeekOfMonth(12), 48);
    });

    test('periodStartWeek', () {
      expect(ProgramCalendar.periodStartWeek(3), 3);
      expect(ProgramCalendar.periodStartWeek(12), 12);
      expect(ProgramCalendar.periodStartWeek(13), 13);
      expect(ProgramCalendar.periodStartWeek(16), 13);
      expect(ProgramCalendar.periodStartWeek(17), 17);
      expect(ProgramCalendar.periodStartWeek(60), 45);
    });

    test('weekStart is the Sunday of the program week', () {
      expect(cal.weekStart(DateTime(2026, 12, 16)), DateTime(2026, 12, 13));
    });
  });

  group('Dates', () {
    test('logical date: before 05:00 belongs to yesterday', () {
      expect(Dates.logicalDate(DateTime(2026, 12, 7, 1, 30)), DateTime(2026, 12, 6));
      expect(Dates.logicalDate(DateTime(2026, 12, 7, 5)), DateTime(2026, 12, 7));
    });

    test('key is local yyyy-MM-dd', () {
      expect(Dates.key(DateTime(2026, 1, 2, 23, 59)), '2026-01-02');
    });
  });
}
