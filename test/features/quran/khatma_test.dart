import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/quran/domain/khatma.dart';
import 'package:yawmi/features/quran/domain/quran_progress.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  final started = DateTime(2026, 12, 2);
  QuranProgress at(int page, {int done = 0}) =>
      QuranProgress(userId: 'u', khatmaStarted: started, currentPage: page, khatmasDone: done);

  group('position', () {
    test('page 1 = nothing read, page 302 = half', () {
      expect(Khatma.readPages(at(1)), 0);
      expect(Khatma.percent(at(1)), 0);
      expect(Khatma.remaining(at(1)), 604);
      expect(Khatma.percent(at(303)), 50);
      expect(Khatma.percent(at(604)), 99); // never 100 before the wrap
    });

    test('+N moves forward, −N back, never before page 1', () {
      expect(Khatma.advance(at(10), 5, today).currentPage, 15);
      expect(Khatma.advance(at(10), -3, today).currentPage, 7);
      expect(Khatma.advance(at(2), -5, today).currentPage, 1);
      expect(Khatma.advance(at(10), 0, today), at(10));
    });

    test('finishing page 604 wraps to a new khatma started today', () {
      final p = Khatma.advance(at(600), 5, today);
      expect(p.currentPage, 1);
      expect(p.khatmasDone, 1);
      expect(p.khatmaStarted, today);

      final over = Khatma.advance(at(600, done: 2), 10, today);
      expect(over.currentPage, 6);
      expect(over.khatmasDone, 3);
    });

    test('an undo right after a wrap unwinds it', () {
      final wrapped = Khatma.advance(at(604), 1, today);
      expect((wrapped.currentPage, wrapped.khatmasDone), (1, 1));
      final undone = Khatma.advance(wrapped, -1, today);
      expect((undone.currentPage, undone.khatmasDone), (604, 0));
    });

    test('setPage clamps to 1..604 and keeps the khatma', () {
      expect(Khatma.setPage(at(5, done: 1), 900).currentPage, 604);
      expect(Khatma.setPage(at(5, done: 1), 0).currentPage, 1);
      expect(Khatma.setPage(at(5, done: 1), 40).khatmasDone, 1);
      expect(Khatma.start('u', DateTime(2026, 12, 20, 15), page: 77).khatmaStarted, today);
    });
  });

  group('pace', () {
    test('null without reading', () {
      expect(Khatma.pace({}, today), isNull);
      expect(Khatma.pace({today: 0}, today), isNull);
    });

    test('averages from the first reading day in the window to today', () {
      // Started 4 days ago (Dec 17): 10 + 0 + 6 + 4 = 20 pages / 4 days.
      final pace = Khatma.pace({
        DateTime(2026, 12, 17): 10,
        DateTime(2026, 12, 19): 6,
        today: 4,
      }, today);
      expect(pace, 5);
    });

    test('only the last 14 days count', () {
      final pace = Khatma.pace({
        DateTime(2026, 12, 6): 100, // 15 days ago: outside
        DateTime(2026, 12, 7): 28, // first day of the window
      }, today);
      expect(pace, 2); // 28 / 14
    });
  });

  group('forecast', () {
    test('today counts as day 1', () {
      // 604 - 4 read = 600 left at 10/day = 60 days, the last is +59.
      expect(Khatma.forecast(at(5), 10, today), DateTime(2027, 2, 17));
      // 1 page left at any pace: today.
      expect(Khatma.forecast(at(604), 3, today), today);
    });

    test('fractional pace rounds the days up', () {
      // 3 pages left at 2/day = 1.5 -> 2 days -> tomorrow.
      expect(Khatma.forecast(at(602), 2, today), DateTime(2026, 12, 21));
    });

    test('no pace, no forecast', () {
      expect(Khatma.forecast(at(5), null, today), isNull);
      expect(Khatma.forecast(at(5), 0, today), isNull);
    });
  });
}
