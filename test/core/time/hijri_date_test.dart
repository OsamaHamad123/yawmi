import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/time/hijri_date.dart';

void main() {
  group('HijriDate (tabular)', () {
    test('matches announced first days of Ramadan', () {
      // Umm al-Qura / Egypt agreed on these; the formula lands on them too.
      expect(HijriDate.fromDate(DateTime(2024, 3, 11)), const HijriDate(1445, 9, 1));
      expect(HijriDate.fromDate(DateTime(2026, 2, 18)), const HijriDate(1447, 9, 1));
      // Expected start of Ramadan 1448 (roadmaps/01: "حوالي 8 فبراير 2027").
      expect(HijriDate.fromDate(DateTime(2027, 2, 8)), const HijriDate(1448, 9, 1));
      expect(HijriDate.fromDate(DateTime(2027, 2, 7)), const HijriDate(1448, 8, 29));
    });

    test('program start 2026-12-06 is in Jumada al-Akhirah 1448', () {
      final h = HijriDate.fromDate(DateTime(2026, 12, 6));
      expect((h.year, h.month), (1448, 6));
      expect(h.isRamadan, isFalse);
    });

    test('Ramadan 1448 runs 30 days, then Shawwal', () {
      final last = HijriDate.fromDate(DateTime(2027, 3, 9));
      expect(last, const HijriDate(1448, 9, 30));
      expect(HijriDate.fromDate(DateTime(2027, 3, 10)), const HijriDate(1448, 10, 1));
    });

    test('adjustDays shifts the date (moon sighting correction)', () {
      final d = DateTime(2027, 2, 8);
      expect(HijriDate.fromDate(d, adjustDays: -1), const HijriDate(1448, 8, 29));
      expect(HijriDate.fromDate(d, adjustDays: 2), const HijriDate(1448, 9, 3));
    });

    test('round-trips every day for 40 years, days in range, no gaps', () {
      var prev = HijriDate.fromDate(DateTime(2000));
      for (var i = 1; i < 40 * 366; i++) {
        final g = DateTime(2000, 1, 1 + i);
        final h = HijriDate.fromDate(g);
        expect(h.toDate(), g, reason: '$g -> $h');
        expect(h.day, inInclusiveRange(1, 30));
        expect(h.month, inInclusiveRange(1, 12));
        final next = h.day == 1;
        if (next) {
          expect(prev.day, inInclusiveRange(29, 30), reason: 'month before $h');
        } else {
          expect(h.day, prev.day + 1);
        }
        prev = h;
      }
    });

    test('ignores the time of day and DST', () {
      expect(
        HijriDate.fromDate(DateTime(2027, 2, 8, 23, 59)),
        HijriDate.fromDate(DateTime(2027, 2, 8)),
      );
    });
  });
}
