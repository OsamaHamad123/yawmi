import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/core/time/local_date.dart';
import 'package:yawmi/core/utils/dates.dart';

/// Egypt's DST in 2027 (per the tz database): clocks jump 00:00 → 01:00 on
/// Friday 2027-04-30 and fall back 00:00 → 23:00 (previous day) on the night
/// of Thursday 2027-10-28. `TZDateTime` lets us test real Cairo instants on
/// any machine (CI runners and Windows dev boxes are not in Cairo).
void main() {
  late tz.Location cairo;
  tz.TZDateTime c(int y, int m, int d, [int h = 0, int min = 0]) =>
      tz.TZDateTime(cairo, y, m, d, h, min);

  setUpAll(() {
    tzdata.initializeTimeZones();
    cairo = tz.getLocation('Africa/Cairo');
  });

  test('the tz data really has the 2027 Cairo switches (guards the test)', () {
    // A "day" across the spring switch is 23h, across the autumn one 25h.
    expect(c(2027, 5, 1).difference(c(2027, 4, 29)).inHours, 47);
    expect(c(2027, 10, 30).difference(c(2027, 10, 28)).inHours, 49);
    expect(c(2026, 12, 6).timeZoneOffset, const Duration(hours: 2));
    expect(c(2027, 6, 1).timeZoneOffset, const Duration(hours: 3));
  });

  group('Dates.daysBetween across Cairo DST', () {
    test('Dec 6 2026 → May 2 2027 is 147 days (old code said 146)', () {
      final from = c(2026, 12, 6);
      final to = c(2027, 5, 2);
      expect(to.difference(from).inHours, 3527, reason: 'the trap: 147*24 - 1');
      expect(Dates.daysBetween(from, to), 147);
    });

    test('each day around the spring switch is one day', () {
      expect(Dates.daysBetween(c(2027, 4, 29), c(2027, 4, 30)), 1);
      expect(Dates.daysBetween(c(2027, 4, 30, 1), c(2027, 5, 1)), 1);
      expect(Dates.daysBetween(c(2027, 4, 29), c(2027, 5, 1)), 2);
    });

    test('each day around the autumn switch is one day', () {
      expect(Dates.daysBetween(c(2027, 10, 28), c(2027, 10, 29)), 1);
      expect(Dates.daysBetween(c(2027, 10, 27), c(2027, 10, 30)), 3);
    });

    test('time of day never matters', () {
      expect(Dates.daysBetween(c(2027, 4, 29, 23, 59), c(2027, 4, 30, 1)), 1);
      expect(Dates.daysBetween(c(2027, 5, 2, 23), c(2027, 5, 2, 1)), 0);
      expect(Dates.daysBetween(c(2027, 5, 2), c(2027, 4, 29)), -3);
    });
  });

  group('ProgramCalendar across Cairo DST', () {
    final cal = ProgramCalendar(DateTime(2026, 12, 6));

    test('every Sunday in the DST season starts a new week', () {
      // May 2 2027 = day 147 = week 22; Oct 24 = day 322 = week 47.
      expect(cal.week(c(2027, 5, 1)), 21);
      expect(cal.week(c(2027, 5, 2)), 22);
      expect(cal.week(c(2027, 5, 2, 0, 30)), 22);
      expect(cal.week(c(2027, 10, 23, 23)), 46);
      expect(cal.week(c(2027, 10, 24)), 47);
      expect(cal.week(c(2027, 10, 31)), 48);
    });

    test('Sunday-by-Sunday from start to Dec 2027 never repeats a week', () {
      var sunday = LocalDate(2026, 12, 6);
      for (var expected = 1; expected <= 56; expected++) {
        final s = c(sunday.year, sunday.month, sunday.day);
        expect(cal.week(s), expected, reason: 'Sunday ${sunday.key}');
        // Saturday before the next Sunday is still the same week.
        final sat = sunday.addDays(6);
        expect(cal.week(c(sat.year, sat.month, sat.day, 23, 59)), expected);
        sunday = sunday.addDays(7);
      }
    });

    test('weekStart / startOfWeek are local midnights on Sundays', () {
      final ws = cal.weekStart(c(2027, 5, 5));
      expect(Dates.key(ws), '2027-05-02');
      expect(ws.hour, 0);
      expect(ws, Dates.dateOnly(ws));
      final w48 = cal.startOfWeek(48);
      expect(Dates.key(w48), '2027-10-31');
      expect(w48.hour, 0);
    });
  });

  group('logical date (05:00 boundary) across Cairo DST', () {
    test('02:00 on the spring-forward night belongs to Apr 29', () {
      expect(Dates.key(Dates.logicalDate(c(2027, 4, 30, 2))), '2027-04-29');
      expect(Dates.key(Dates.logicalDate(c(2027, 4, 30, 5))), '2027-04-30');
    });

    test('00:30 on the fall-back night belongs to Oct 28', () {
      expect(Dates.key(Dates.logicalDate(c(2027, 10, 29, 0, 30))), '2027-10-28');
      expect(Dates.logicalDate(c(2027, 10, 29, 0, 30)).hour, 0);
    });

    test('Dates.addDays stays on midnight', () {
      final d = Dates.addDays(DateTime(2027, 4, 29), 1);
      expect(d, DateTime(2027, 4, 30));
      expect(Dates.addDays(DateTime(2027, 10, 28), 1), DateTime(2027, 10, 29));
      expect(Dates.addDays(DateTime(2027, 3, 1), -1), DateTime(2027, 2, 28));
    });
  });
}
