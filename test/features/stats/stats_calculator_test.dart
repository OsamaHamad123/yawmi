import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/stats/domain/stats_calculator.dart';

DayLog _day(
  DateTime date, {
  int prayers = 0,
  int quran = 0,
  bool gym = false,
  String? sleepAt,
  String? wakeAt,
  int focus = 0,
  int english = 0,
}) => DayLog(
  userId: 'u',
  date: date,
  fajr: prayers > 0,
  dhuhr: prayers > 1,
  asr: prayers > 2,
  maghrib: prayers > 3,
  isha: prayers > 4,
  quranPages: quran,
  gym: gym,
  sleepAt: sleepAt,
  wakeAt: wakeAt,
  focusSessions: focus,
  englishMinutes: english,
);

void main() {
  // 2026-12-10 is a Thursday; the calendar week started Sunday 2026-12-06.
  final today = DateTime(2026, 12, 10);
  DateTime ago(int n) => DateTime(2026, 12, 10 - n);

  group('summarize', () {
    test('prayer percentages over days × 5, per prayer over days', () {
      final s = StatsCalculator.summarize(
        [_day(ago(0), prayers: 5), _day(ago(1), prayers: 2)],
        today: today,
        period: 7,
      );
      expect(s.prayersPct, closeTo(7 / 35, 1e-9));
      expect(s.perPrayerPct[0], closeTo(2 / 7, 1e-9)); // fajr both days
      expect(s.perPrayerPct[4], closeTo(1 / 7, 1e-9)); // isha only today
      expect(s.hasData, isTrue);
    });

    test('days before the first logged day are not counted as misses', () {
      final s = StatsCalculator.summarize(
        [_day(ago(0), prayers: 5), _day(ago(1), prayers: 2)],
        today: today,
        period: 30,
        since: ago(1),
      );
      expect(s.days, 2);
      expect(s.prayersPct, closeTo(7 / 10, 1e-9));
    });

    test('totals, averages and ignores days outside the period', () {
      final s = StatsCalculator.summarize(
        [
          _day(ago(0), quran: 4, gym: true, focus: 2, english: 15),
          _day(ago(6), quran: 3, gym: true, focus: 1, english: 10),
          _day(ago(7), quran: 100, gym: true), // outside 7-day window
        ],
        today: today,
        period: 7,
      );
      expect(s.quranTotal, 7);
      expect(s.quranAvg, closeTo(1, 1e-9));
      expect(s.gymCount, 2);
      expect(s.focusTotal, 3);
      expect(s.englishTotal, 25);
      expect(s.sleep, hasLength(7));
      expect(s.sleep.first.date, ago(6));
      expect(s.sleep.last.date, today);
    });

    test('no logs → hasData false', () {
      final s = StatsCalculator.summarize([_day(ago(1))], today: today, period: 7);
      expect(s.hasData, isFalse);
      expect(s.prayersPct, 0);
    });
  });

  group('sleep times', () {
    test('after midnight plots above late evening', () {
      expect(StatsCalculator.sleepHour('23:00:00'), 23);
      expect(StatsCalculator.sleepHour('01:30:00'), 25.5);
      expect(StatsCalculator.sleepHour('01:00')! > StatsCalculator.sleepHour('23:00')!, isTrue);
      expect(StatsCalculator.sleepHour(null), isNull);
    });

    test('wake times stay as hour of day', () {
      expect(StatsCalculator.wakeHour('06:15:00'), 6.25);
    });

    test('summary carries sleep/wake per day index', () {
      final s = StatsCalculator.summarize(
        [_day(ago(0), sleepAt: '00:30:00', wakeAt: '07:00:00')],
        today: today,
        period: 7,
      );
      expect(s.sleep.last.sleep, 24.5);
      expect(s.sleep.last.wake, 7);
      expect(s.sleep.first.sleep, isNull);
      expect(s.hasSleepData, isTrue);
    });
  });

  group('streaks', () {
    test('all-prayers streak counts consecutive days ending today', () {
      final st = StatsCalculator.streaks([
        _day(ago(0), prayers: 5),
        _day(ago(1), prayers: 5),
        _day(ago(2), prayers: 5),
        _day(ago(3), prayers: 4), // breaks
        _day(ago(4), prayers: 5),
      ], today: today);
      expect(st.allPrayers, 3);
    });

    test('unfinished today does not break the streak', () {
      final st = StatsCalculator.streaks([
        _day(ago(0), prayers: 2),
        _day(ago(1), prayers: 5, quran: 2),
        _day(ago(2), prayers: 5, quran: 1),
      ], today: today);
      expect(st.allPrayers, 2);
      expect(st.quran, 2);
    });

    test('a missing day breaks the streak', () {
      final st = StatsCalculator.streaks([
        _day(ago(0), quran: 1),
        _day(ago(2), quran: 1),
      ], today: today);
      expect(st.quran, 1);
    });

    test('a sick / off day skips instead of breaking (day mode)', () {
      final st = StatsCalculator.streaks([
        _day(ago(0), prayers: 5, quran: 1),
        _day(ago(1)).copyWith(dayMode: 'sick'),
        _day(ago(2), prayers: 5, quran: 1),
        _day(ago(3), quran: 1).copyWith(dayMode: 'off'), // done anyway: counts
        _day(ago(4), prayers: 5, quran: 1),
        _day(ago(5)).copyWith(dayMode: 'light'), // light still breaks
        _day(ago(6), prayers: 5, quran: 1),
      ], today: today);
      expect(st.allPrayers, 3);
      expect(st.quran, 4);
    });

    test('gym count this week starts on Sunday', () {
      final st = StatsCalculator.streaks([
        _day(DateTime(2026, 12, 5), gym: true), // Saturday, last week
        _day(DateTime(2026, 12, 6), gym: true), // Sunday
        _day(DateTime(2026, 12, 8), gym: true),
        _day(today, gym: true),
      ], today: today);
      expect(st.gymThisWeek, 3);
    });

    test('empty history → zeros', () {
      final st = StatsCalculator.streaks(const [], today: today);
      expect(st, const Streaks(allPrayers: 0, quran: 0, gymThisWeek: 0));
    });
  });
}
