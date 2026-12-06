import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';

/// One x-position on the sleep/wake chart. Hours are fractional
/// (23.5 = 23:30); sleep after midnight is 24+ (01:00 = 25).
class SleepPoint extends Equatable {
  const SleepPoint({required this.index, required this.date, this.sleep, this.wake});

  /// 0 = first (oldest) day of the period.
  final int index;
  final DateTime date;
  final double? sleep;
  final double? wake;

  @override
  List<Object?> get props => [index, date, sleep, wake];
}

class StatsSummary extends Equatable {
  const StatsSummary({
    required this.days,
    required this.prayersPct,
    required this.perPrayerPct,
    required this.quranTotal,
    required this.quranAvg,
    required this.gymCount,
    required this.focusTotal,
    required this.englishTotal,
    required this.sleep,
    required this.hasData,
  });

  final int days;

  /// 0..1: logged prayers / (days × 5).
  final double prayersPct;

  /// 0..1 per prayer, in order fajr, dhuhr, asr, maghrib, isha.
  final List<double> perPrayerPct;
  final int quranTotal;
  final double quranAvg;
  final int gymCount;
  final int focusTotal;
  final int englishTotal;

  /// One point per day of the period (values null when not logged).
  final List<SleepPoint> sleep;

  /// False when nothing at all was logged in the period (→ empty state).
  final bool hasData;

  bool get hasSleepData => sleep.any((p) => p.sleep != null || p.wake != null);

  @override
  List<Object?> get props => [
    days,
    prayersPct,
    perPrayerPct,
    quranTotal,
    quranAvg,
    gymCount,
    focusTotal,
    englishTotal,
    sleep,
    hasData,
  ];
}

class Streaks extends Equatable {
  const Streaks({required this.allPrayers, required this.quran, required this.gymThisWeek});

  /// Consecutive days (ending today or yesterday) with all 5 prayers.
  final int allPrayers;

  /// Consecutive days (ending today or yesterday) with ≥ 1 Quran page.
  final int quran;

  /// Gym days since this calendar week's Sunday.
  final int gymThisWeek;

  @override
  List<Object?> get props => [allPrayers, quran, gymThisWeek];
}

/// Pure stats math over a list of [DayLog]s: no Flutter, no IO, no clock
/// (today is passed in) so every rule is unit-testable.
abstract final class StatsCalculator {
  /// Before this hour a sleep time counts as "after midnight" (→ +24h).
  /// Noon is a safe split: nobody goes to bed for the night at 13:00.
  static const _afterMidnightCutoff = 12;

  static Map<String, DayLog> _byKey(Iterable<DayLog> days) => {
    for (final d in days) Dates.key(d.date): d,
  };

  static DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  static double? _hours(String? time) {
    final t = Dates.parseTime(time);
    return t == null ? null : t.hour + t.minute / 60;
  }

  /// Sleep time as a continuous value: 23:00 → 23, 01:00 → 25.
  static double? sleepHour(String? time) {
    final h = _hours(time);
    if (h == null) return null;
    return h < _afterMidnightCutoff ? h + 24 : h;
  }

  static double? wakeHour(String? time) => _hours(time);

  static StatsSummary summarize(
    Iterable<DayLog> days, {
    required DateTime today,
    required int period,
    DateTime? since,
  }) {
    final map = _byKey(days);
    // Days before [since] (the first logged day) aren't misses: on day 3
    // the view says "٣ من ١٥", not "٣ من ٣٥".
    if (since != null) {
      final span = Dates.daysBetween(Dates.dateOnly(since), Dates.dateOnly(today)) + 1;
      if (span >= 1 && span < period) period = span;
    }
    final start = _addDays(Dates.dateOnly(today), -(period - 1));

    final perPrayer = List<int>.filled(5, 0);
    var quran = 0, gym = 0, focus = 0, english = 0;
    var hasData = false;
    final sleep = <SleepPoint>[];

    for (var i = 0; i < period; i++) {
      final date = _addDays(start, i);
      final d = map[Dates.key(date)];
      sleep.add(
        SleepPoint(index: i, date: date, sleep: sleepHour(d?.sleepAt), wake: wakeHour(d?.wakeAt)),
      );
      if (d == null) continue;
      if (!d.isUntouched) hasData = true;
      final flags = [d.fajr, d.dhuhr, d.asr, d.maghrib, d.isha];
      for (var p = 0; p < 5; p++) {
        if (flags[p]) perPrayer[p]++;
      }
      quran += d.quranPages;
      if (d.gym) gym++;
      focus += d.focusSessions;
      english += d.englishMinutes;
    }

    final totalPrayers = perPrayer.fold<int>(0, (a, b) => a + b);
    return StatsSummary(
      days: period,
      prayersPct: totalPrayers / (period * 5),
      perPrayerPct: [for (final c in perPrayer) c / period],
      quranTotal: quran,
      quranAvg: quran / period,
      gymCount: gym,
      focusTotal: focus,
      englishTotal: english,
      sleep: sleep,
      hasData: hasData,
    );
  }

  static Streaks streaks(Iterable<DayLog> days, {required DateTime today}) {
    final map = _byKey(days);
    final t = Dates.dateOnly(today);

    // Sunday-based calendar week (DateTime.sunday == 7 → 7 % 7 == 0).
    final weekStart = _addDays(t, -(t.weekday % 7));
    var gymWeek = 0;
    for (var d = weekStart; !d.isAfter(t); d = _addDays(d, 1)) {
      if (map[Dates.key(d)]?.gym ?? false) gymWeek++;
    }

    return Streaks(
      allPrayers: _streak(map, t, (d) => d.prayersDone == 5),
      quran: _streak(map, t, (d) => d.quranPages >= 1),
      gymThisWeek: gymWeek,
    );
  }

  /// Counts back from today. Today not done yet doesn't break the streak
  /// (the day isn't over), so in that case we start counting from yesterday.
  /// A sick / off day (`DayMode.pausesStreaks`) that isn't done is skipped:
  /// it neither counts nor breaks the streak.
  static int _streak(Map<String, DayLog> map, DateTime today, bool Function(DayLog) ok) {
    bool okOn(DateTime d) {
      final log = map[Dates.key(d)];
      return log != null && ok(log);
    }

    bool pausedOn(DateTime d) => map[Dates.key(d)]?.mode.pausesStreaks ?? false;

    var day = okOn(today) ? today : _addDays(today, -1);
    var count = 0;
    while (true) {
      if (okOn(day)) {
        count++;
      } else if (!pausedOn(day)) {
        break;
      }
      day = _addDays(day, -1);
    }
    return count;
  }
}
