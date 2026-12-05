import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/core/time/local_date.dart';
import 'package:yawmi/core/utils/dates.dart';

void main() {
  group('LocalDate', () {
    test('normalises overflow and formats keys', () {
      expect(LocalDate(2027, 1, 32).key, '2027-02-01');
      expect(LocalDate(2027, 3, 0).key, '2027-02-28');
      expect(LocalDate.parse('2027-05-02'), LocalDate(2027, 5, 2));
    });

    test('daysUntil and addDays are inverse', () {
      final a = LocalDate(2026, 12, 6);
      final b = LocalDate(2027, 12, 5);
      expect(a.daysUntil(b), 364);
      expect(a.addDays(364), b);
      expect(b.daysUntil(a), -364);
    });

    test('logical date uses the boundary hour', () {
      expect(LocalDate.logical(DateTime(2026, 12, 10, 4, 59)), LocalDate(2026, 12, 9));
      expect(LocalDate.logical(DateTime(2026, 12, 10, 5)), LocalDate(2026, 12, 10));
      expect(LocalDate.logical(DateTime(2027, 1, 1, 1)), LocalDate(2026, 12, 31));
      expect(
        LocalDate.logical(DateTime(2026, 12, 10, 2), boundaryHour: 0),
        LocalDate(2026, 12, 10),
      );
    });

    test('weekday and ordering', () {
      expect(LocalDate(2026, 12, 6).weekday, DateTime.sunday);
      expect(LocalDate(2026, 12, 6).isBefore(LocalDate(2026, 12, 7)), isTrue);
      expect(LocalDate(2026, 12, 6).toDateTime(), DateTime(2026, 12, 6));
    });
  });

  group('program start snaps to Sunday', () {
    test('sundayOnOrBefore', () {
      expect(ProgramCalendar.sundayOnOrBefore(DateTime(2026, 12, 6)), DateTime(2026, 12, 6));
      expect(ProgramCalendar.sundayOnOrBefore(DateTime(2026, 12, 8, 15)), DateTime(2026, 12, 6));
      expect(ProgramCalendar.sundayOnOrBefore(DateTime(2026, 12, 12)), DateTime(2026, 12, 6));
      expect(ProgramCalendar.sundayOnOrBefore(DateTime(2026, 12, 13)), DateTime(2026, 12, 13));
    });

    test('a Tuesday start still gives Sunday-based weeks', () {
      final cal = ProgramCalendar(DateTime(2026, 12, 8));
      expect(cal.start, DateTime(2026, 12, 6));
      expect(Dates.key(cal.weekStart(DateTime(2026, 12, 15))), '2026-12-13');
    });
  });

  group('UtcDateTimeConverter', () {
    test('writes UTC with Z so Postgres does not shift it', () {
      const conv = UtcDateTimeConverter();
      final local = DateTime(2026, 12, 10, 14, 30);
      final json = conv.toJson(local);
      expect(json.endsWith('Z'), isTrue);
      expect(conv.fromJson(json).isAtSameMomentAs(local), isTrue);
    });

    test('nullable variant passes null through', () {
      const conv = NullableUtcDateTimeConverter();
      expect(conv.toJson(null), isNull);
      expect(conv.fromJson(null), isNull);
    });
  });
}
