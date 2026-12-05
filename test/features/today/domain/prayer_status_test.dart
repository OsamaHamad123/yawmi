import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';

import 'fixed_times.dart';

void main() {
  final dec10 = DateTime(2026, 12, 10);
  final dec11 = DateTime(2026, 12, 11);
  final t10 = times(dec10);
  final fajr11 = DateTime(2026, 12, 11, 5);

  PrayerStatus status(Prayer p, DateTime now, {bool logged = false, bool late = false}) =>
      PrayerTiming.status(
        prayer: p,
        times: t10,
        nextFajr: fajr11,
        now: now,
        logged: logged,
        late: late,
      );

  group('status', () {
    test('before its adhan = upcoming, in its window = due', () {
      expect(status(Prayer.asr, DateTime(2026, 12, 10, 14, 59)), PrayerStatus.upcoming);
      expect(status(Prayer.asr, DateTime(2026, 12, 10, 15)), PrayerStatus.due);
      expect(status(Prayer.asr, DateTime(2026, 12, 10, 16, 59)), PrayerStatus.due);
    });

    test('once the next adhan is in, an unlogged prayer is missed', () {
      expect(status(Prayer.asr, DateTime(2026, 12, 10, 17)), PrayerStatus.missed);
      expect(status(Prayer.fajr, DateTime(2026, 12, 10, 14)), PrayerStatus.missed);
    });

    test('logged prayers are done, late or on time as stored', () {
      final now = DateTime(2026, 12, 10, 20);
      expect(status(Prayer.fajr, now, logged: true), PrayerStatus.doneOnTime);
      expect(status(Prayer.fajr, now, logged: true, late: true), PrayerStatus.doneLate);
      // "late" alone never shows without the log.
      expect(status(Prayer.fajr, now, late: true), PrayerStatus.missed);
    });

    test('Isha after midnight is still due (its window ends at Fajr)', () {
      expect(status(Prayer.isha, DateTime(2026, 12, 11, 0, 30)), PrayerStatus.due);
      expect(status(Prayer.isha, DateTime(2026, 12, 11, 4, 59)), PrayerStatus.due);
      expect(status(Prayer.isha, DateTime(2026, 12, 11, 5)), PrayerStatus.missed);
    });

    test('statuses() covers all five', () {
      final all = PrayerTiming.statuses(
        times: t10,
        nextFajr: fajr11,
        now: DateTime(2026, 12, 10, 15, 30),
        logged: {Prayer.fajr},
        late: {Prayer.fajr},
      );
      expect(all, {
        Prayer.fajr: PrayerStatus.doneLate,
        Prayer.dhuhr: PrayerStatus.missed,
        Prayer.asr: PrayerStatus.due,
        Prayer.maghrib: PrayerStatus.upcoming,
        Prayer.isha: PrayerStatus.upcoming,
      });
    });
  });

  group('isLate', () {
    test('logging inside the window is on time, after it is late', () {
      expect(
        PrayerTiming.isLate(Prayer.dhuhr, t10, fajr11, DateTime(2026, 12, 10, 14, 59)),
        isFalse,
      );
      expect(PrayerTiming.isLate(Prayer.dhuhr, t10, fajr11, DateTime(2026, 12, 10, 15)), isTrue);
    });

    test('Isha at 00:30 is on time; at 05:10 it is late', () {
      expect(PrayerTiming.isLate(Prayer.isha, t10, fajr11, DateTime(2026, 12, 11, 0, 30)), isFalse);
      expect(PrayerTiming.isLate(Prayer.isha, t10, fajr11, DateTime(2026, 12, 11, 5, 10)), isTrue);
    });

    test('logging before the adhan (in advance) is not late', () {
      expect(PrayerTiming.isLate(Prayer.isha, t10, fajr11, DateTime(2026, 12, 10, 9)), isFalse);
    });
  });

  group('current / latest', () {
    final t11 = times(dec11);
    final fajr12 = DateTime(2026, 12, 12, 5);

    PrayerWindow current(DateTime now) =>
        PrayerTiming.current(now: now, yesterday: t10, today: t11, tomorrowFajr: fajr12);

    test('00:30 belongs to yesterday\'s Isha', () {
      final w = current(DateTime(2026, 12, 11, 0, 30));
      expect(w.prayer, Prayer.isha);
      expect(w.date, dec10);
      expect(w.end, DateTime(2026, 12, 11, 5));
    });

    test('mid-afternoon is Asr of today', () {
      final w = current(DateTime(2026, 12, 11, 15, 10));
      expect(w.prayer, Prayer.asr);
      expect(w.date, dec11);
      expect(w.contains(DateTime(2026, 12, 11, 16)), isTrue);
    });

    test('late evening is today\'s Isha until tomorrow\'s Fajr', () {
      final w = current(DateTime(2026, 12, 11, 23));
      expect(w.prayer, Prayer.isha);
      expect(w.end, fajr12);
    });

    test('latest(): a prayer that has not started today goes to yesterday', () {
      final now = DateTime(2026, 12, 11, 0, 30);
      final isha = PrayerTiming.latest(
        prayer: Prayer.isha,
        now: now,
        yesterday: t10,
        today: t11,
        tomorrowFajr: fajr12,
      );
      expect(isha.date, dec10);
      final dhuhr = PrayerTiming.latest(
        prayer: Prayer.dhuhr,
        now: DateTime(2026, 12, 11, 13),
        yesterday: t10,
        today: t11,
        tomorrowFajr: fajr12,
      );
      expect(dhuhr.date, dec11);
    });
  });
}
