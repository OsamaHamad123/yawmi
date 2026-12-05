import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';

import 'fixed_times.dart';

void main() {
  // Thursday: a gym day with the default targets (Sun/Tue/Thu, sleep 23:00).
  final dec10 = DateTime(2026, 12, 10);

  NowSuggestion suggest(
    DateTime now, {
    bool currentLogged = false,
    bool wake = true,
    bool sleep = false,
    bool gym = false,
    Map<Prayer, PrayerStatus> statuses = const {},
  }) {
    final today = times(now);
    final tomorrowFajr = times(DateTime(now.year, now.month, now.day + 1))[Prayer.fajr];
    final current = PrayerTiming.current(
      now: now,
      yesterday: times(DateTime(now.year, now.month, now.day - 1)),
      today: today,
      tomorrowFajr: tomorrowFajr,
    );
    return NowRules.suggest(
      NowInputs(
        now: now,
        current: current,
        currentLogged: currentLogged,
        todayTimes: today,
        tomorrowFajr: tomorrowFajr,
        wakeLogged: wake,
        sleepLogged: sleep,
        gymLogged: gym,
        liveStatuses: statuses,
      ),
    );
  }

  test('morning without wake time asks when you woke up first', () {
    expect(suggest(DateTime(2026, 12, 10, 6), wake: false), const NowWake());
  });

  test('a due prayer: "صلّيت الظهر" with the next adhan', () {
    final s = suggest(DateTime(2026, 12, 10, 12, 12));
    expect(s, isA<NowPrayer>());
    final p = s as NowPrayer;
    expect(p.window.prayer, Prayer.dhuhr);
    expect(p.next, Prayer.asr);
    expect(p.nextAt, DateTime(2026, 12, 10, 15));
  });

  test('gym day after Asr, prayer logged, gym not logged', () {
    expect(suggest(DateTime(2026, 12, 10, 15, 30), currentLogged: true), const NowGym());
    expect(suggest(DateTime(2026, 12, 10, 15, 30), currentLogged: true, gym: true), isA<NowIdle>());
    // Friday is not a gym day.
    final fri = suggest(DateTime(2026, 12, 11, 15, 30), currentLogged: true);
    expect(fri, isA<NowIdle>());
  });

  test('the hour before the sleep target is wind-down, after it "رايح تنام؟"', () {
    expect(
      suggest(DateTime(2026, 12, 10, 22, 10), currentLogged: true, gym: true),
      const NowWindDown(targetHour: 23, targetMinute: 0),
    );
    expect(
      suggest(DateTime(2026, 12, 10, 23, 20), currentLogged: true, gym: true),
      const NowSleep(),
    );
  });

  test('after midnight with Isha unlogged, the prayer comes before sleep', () {
    final s = suggest(DateTime(2026, 12, 11, 0, 30), gym: true);
    expect(s, isA<NowPrayer>());
    expect((s as NowPrayer).window.date, dec10);
    expect(s.next, Prayer.fajr);
  });

  test('after midnight, Isha logged and no sleep yet: "رايح تنام؟"', () {
    expect(suggest(DateTime(2026, 12, 11, 1), currentLogged: true, gym: true), const NowSleep());
  });

  test('nothing to do: idle, allDone only if no prayer is due/missed', () {
    final done = suggest(
      DateTime(2026, 12, 10, 13),
      currentLogged: true,
      statuses: const {Prayer.fajr: PrayerStatus.doneOnTime, Prayer.dhuhr: PrayerStatus.doneLate},
    );
    expect(done, NowIdle(next: Prayer.asr, nextAt: DateTime(2026, 12, 10, 15), allDone: true));
    final missed = suggest(
      DateTime(2026, 12, 10, 13),
      currentLogged: true,
      statuses: const {Prayer.fajr: PrayerStatus.missed},
    );
    expect((missed as NowIdle).allDone, isFalse);
  });

  test('TodayTargets.isGymDay uses weekdays', () {
    const t = TodayTargets();
    expect(t.isGymDay(DateTime(2026, 12, 6)), isTrue); // Sunday
    expect(t.isGymDay(DateTime(2026, 12, 7)), isFalse); // Monday
  });
}
