import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/catch_up/domain/catch_up_plan.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';

void main() {
  final day = DayLog.empty('u', DateTime(2026, 12, 10));
  const statuses = {
    Prayer.fajr: PrayerStatus.doneOnTime,
    Prayer.dhuhr: PrayerStatus.missed,
    Prayer.asr: PrayerStatus.doneLate,
    Prayer.maghrib: PrayerStatus.missed,
    Prayer.isha: PrayerStatus.due,
  };

  test('asks prayers whose time came, then Quran, gym, wake, main task', () {
    final items = CatchUpPlan.build(
      day: day.copyWith(mainTask: 'CV'),
      statuses: statuses,
      gymDay: true,
      usualPages: 5,
      usualWake: 390,
    );
    expect(items, const [
      CatchUpPrayer(Prayer.dhuhr),
      CatchUpPrayer(Prayer.maghrib),
      CatchUpPrayer(Prayer.isha),
      CatchUpQuran(5),
      CatchUpGym(),
      CatchUpWake(390),
      CatchUpMainTask('CV'),
    ]);
  });

  test('a fully logged day asks nothing', () {
    final full = day.copyWith(
      quranPages: 3,
      gym: true,
      wakeAt: '06:00:00',
      mainTask: 'CV',
      mainTaskDone: true,
    );
    final items = CatchUpPlan.build(
      day: full,
      statuses: {for (final p in Prayer.values) p: PrayerStatus.doneOnTime},
      gymDay: true,
      usualPages: 5,
    );
    expect(items, isEmpty);
  });

  test('no gym card on a rest day; upcoming prayers are not asked', () {
    final items = CatchUpPlan.build(
      day: day.copyWith(quranPages: 1, wakeAt: '06:00:00'),
      statuses: const {Prayer.isha: PrayerStatus.upcoming},
      gymDay: false,
      usualPages: 5,
    );
    expect(items, isEmpty);
  });

  test('usual pages = the most common recent count, else the target', () {
    expect(CatchUpPlan.usualPages([2, 5, 5, 0, 3], fallback: 4), 5);
    expect(CatchUpPlan.usualPages([2, 3], fallback: 4), 3);
    expect(CatchUpPlan.usualPages([0, 0], fallback: 4), 4);
  });

  test('usual wake = median, rounded to 5 minutes', () {
    expect(CatchUpPlan.usualTime(['06:12:00', '06:40:00', null, '07:01:00']), 400);
    expect(CatchUpPlan.usualTime(['06:00:00', '06:31:00']), 375);
    expect(CatchUpPlan.usualTime([null]), isNull);
  });
}
