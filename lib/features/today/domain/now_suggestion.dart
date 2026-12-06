import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../onboarding/domain/onboarding_targets.dart';
import 'day_ritual.dart';
import 'prayer_status.dart';

/// The one thing the NowCard suggests (UX 03 §4.2, "what do I do now?").
sealed class NowSuggestion extends Equatable {
  const NowSuggestion();
}

/// Morning, no wake-up time yet: "صباح الخير. إمتى صحيت؟".
///
/// [detectedAt]: the first time the app was opened today after Fajr,
/// rounded to 5 minutes ("detect, then confirm"): the card asks
/// "صحيت الساعة X؟" with a one-tap confirm. Null = nothing detected.
final class NowWake extends NowSuggestion {
  const NowWake({this.detectedAt});
  final DateTime? detectedAt;
  @override
  List<Object?> get props => [detectedAt];
}

/// A prayer's time is in and it isn't logged: "صلّيت الظهر ✓".
final class NowPrayer extends NowSuggestion {
  const NowPrayer({required this.window, required this.next, required this.nextAt});

  final PrayerWindow window;

  /// The prayer after it (Fajr after Isha) and when its adhan is.
  final Prayer next;
  final DateTime nextAt;

  @override
  List<Object?> get props => [window.date, window.prayer, next, nextAt];
}

/// Gym day, after Asr, not logged: "يوم جيم. رحت؟".
final class NowGym extends NowSuggestion {
  const NowGym();
  @override
  List<Object?> get props => const [];
}

/// Evening, the day isn't closed yet: "سكّر يومك" → the Tomorrow card
/// (02-features E2). [mainTask] = today's main task, if any.
final class NowShutdown extends NowSuggestion {
  const NowShutdown({this.mainTask});
  final String? mainTask;
  @override
  List<Object?> get props => [mainTask];
}

/// The hour before the sleep target: "قرّب وقت النوم".
final class NowWindDown extends NowSuggestion {
  const NowWindDown({required this.targetHour, required this.targetMinute});
  final int targetHour;
  final int targetMinute;
  @override
  List<Object?> get props => [targetHour, targetMinute];
}

/// Past the sleep target, sleep not logged: "رايح تنام؟".
final class NowSleep extends NowSuggestion {
  const NowSleep();
  @override
  List<Object?> get props => const [];
}

/// Nothing to log right now: a calm line with the next adhan.
final class NowIdle extends NowSuggestion {
  const NowIdle({required this.next, required this.nextAt, required this.allDone});

  final Prayer next;
  final DateTime nextAt;

  /// Every prayer whose time came is logged.
  final bool allDone;

  @override
  List<Object?> get props => [next, nextAt, allDone];
}

/// Daily targets Today and the notifications use. Built from the personal
/// targets (onboarding / Settings "أهدافي") via [TodayTargets.personal];
/// the defaults below match the onboarding defaults.
class TodayTargets extends Equatable {
  const TodayTargets({
    this.gymWeekdays = const {DateTime.sunday, DateTime.tuesday, DateTime.thursday},
    this.sleepHour = 23,
    this.sleepMinute = 0,
    this.gymAfterMaghrib,
    this.quranPages = 5,
  });

  /// From the personal targets object.
  factory TodayTargets.personal(OnboardingTargets t) => TodayTargets(
    gymWeekdays: t.gymWeekdays,
    sleepHour: t.sleepMinutes ~/ 60,
    sleepMinute: t.sleepMinutes % 60,
    quranPages: t.quranPagesPerDay,
  );

  /// `DateTime.weekday` values.
  final Set<int> gymWeekdays;

  /// Target bedtime; the wind-down card shows during the hour before it.
  final int sleepHour;
  final int sleepMinute;

  /// Null = the gym suggestion starts at Asr. Set in Ramadan (F4): it
  /// starts this long after Maghrib (iftar) instead.
  final Duration? gymAfterMaghrib;

  /// Daily Quran pages: the tile counts as done at this many.
  final int quranPages;

  bool isGymDay(DateTime date) => gymWeekdays.contains(date.weekday);

  /// The same targets, lighter: comeback week uses 0.5. Quran never goes
  /// below one page; gym days and bedtime stay (those are about rhythm,
  /// not volume).
  TodayTargets scaled(double factor) => TodayTargets(
    gymWeekdays: gymWeekdays,
    sleepHour: sleepHour,
    sleepMinute: sleepMinute,
    gymAfterMaghrib: gymAfterMaghrib,
    quranPages: (quranPages * factor).ceil().clamp(1, quranPages),
  );

  /// The personal targets, eased in over the program's first weeks so day
  /// one asks for what the plan asks for, not the end goal (start tiny,
  /// then step up: failing on day one teaches "the day is ruined anyway").
  ///
  /// - Quran: 1 page in week 1, then up to the target by week 4.
  /// - Bedtime: 01:00 in week 1 (when the target is earlier), 30 min
  ///   earlier each week until the target.
  /// - Gym: optional in week 1 (no gym days), the picked days after.
  ///
  /// [week] is the program week; before the start counts as week 1.
  TodayTargets ramped(int week) {
    if (week >= rampWeeks + 1) return this;
    final w = week < 1 ? 1 : week;
    final pages = w == 1 ? 1 : (quranPages * (w - 1) / (rampWeeks - 1)).ceil();
    // Bedtimes compared as minutes past noon, so 23:00 < 01:00.
    int late(int minutes) => (minutes - 12 * 60) % (24 * 60);
    final target = late(sleepHour * 60 + sleepMinute);
    final eased = late(rampSleepStart) - 30 * (w - 1);
    final bed = eased > target ? (eased + 12 * 60) % (24 * 60) : sleepHour * 60 + sleepMinute;
    return TodayTargets(
      gymWeekdays: w == 1 ? const <int>{} : gymWeekdays,
      sleepHour: bed ~/ 60,
      sleepMinute: bed % 60,
      gymAfterMaghrib: gymAfterMaghrib,
      quranPages: pages.clamp(1, quranPages),
    );
  }

  /// The plan's "minimum day" (اليوم الأدنى): on a hard day, the five
  /// prayers, one page and the bedtime are the whole day, and it counts
  /// (the habit chain keeps going). Bedtime stays; the gym is off.
  TodayTargets minimum() => TodayTargets(
    gymWeekdays: const <int>{},
    sleepHour: sleepHour,
    sleepMinute: sleepMinute,
    gymAfterMaghrib: gymAfterMaghrib,
    quranPages: 1,
  );

  /// Weeks it takes to reach the full targets.
  static const rampWeeks = 4;

  /// Week-1 bedtime, minutes after midnight (01:00).
  static const rampSleepStart = 60;

  @override
  List<Object?> get props => [gymWeekdays, sleepHour, sleepMinute, gymAfterMaghrib, quranPages];
}

/// What the suggestion depends on, resolved by the cubit from the cache.
class NowInputs {
  const NowInputs({
    required this.now,
    required this.current,
    required this.currentLogged,
    required this.todayTimes,
    required this.tomorrowFajr,
    required this.wakeLogged,
    required this.sleepLogged,
    required this.gymLogged,
    required this.liveStatuses,
    this.targets = const TodayTargets(),
    this.shutdownDone = true,
    this.mainTask,
    this.firstOpenAt,
  });

  final DateTime now;

  /// First app open of the calendar day at or after Fajr (device-only),
  /// the wake-up guess. Null = unknown.
  final DateTime? firstOpenAt;

  /// The prayer window containing [now] and whether it is logged.
  final PrayerWindow current;
  final bool currentLogged;

  /// Calendar-today's prayer times (for Asr / the next adhan).
  final DayPrayerTimes todayTimes;
  final DateTime tomorrowFajr;

  /// `wake_at` of the calendar day, `sleep_at` of the logical day.
  final bool wakeLogged;
  final bool sleepLogged;
  final bool gymLogged;

  /// Statuses of the live day (for "all done so far").
  final Map<Prayer, PrayerStatus> liveStatuses;
  final TodayTargets targets;

  /// The evening ritual of the logical day is done (or skipped).
  /// Defaults to true so callers that don't know about it never see it.
  final bool shutdownDone;

  /// Main task of the logical day (shown on the shutdown card).
  final String? mainTask;
}

abstract final class NowRules {
  /// Priority (UX table): wake → due prayer → gym → shutdown → wind-down →
  /// sleep → idle. The shutdown sits before wind-down on purpose: closing
  /// the day IS the first step of winding down, and it takes 2 minutes.
  static NowSuggestion suggest(NowInputs i) {
    final now = i.now;
    final fajr = i.todayTimes[Prayer.fajr];
    final dhuhr = i.todayTimes[Prayer.dhuhr];
    if (!i.wakeLogged && !now.isBefore(fajr) && now.isBefore(dhuhr)) {
      return NowWake(
        detectedAt: detectedWake(i.firstOpenAt, fajr: fajr, now: now),
      );
    }

    final (next, nextAt) = _next(i.current);
    if (!i.currentLogged) {
      return NowPrayer(window: i.current, next: next, nextAt: nextAt);
    }

    final afterIftar = i.targets.gymAfterMaghrib;
    final gymFrom = afterIftar == null
        ? i.todayTimes[Prayer.asr]
        : i.todayTimes[Prayer.maghrib].add(afterIftar);
    if (i.targets.isGymDay(Dates.logicalDate(now)) &&
        !i.gymLogged &&
        !now.isBefore(gymFrom) &&
        _sinceBoundary(now) < _sinceBoundaryHm(i.targets.sleepHour, i.targets.sleepMinute) - 60) {
      return const NowGym();
    }

    if (!i.shutdownDone &&
        !i.sleepLogged &&
        DayRitual.isShutdownTime(now, i.todayTimes[Prayer.isha])) {
      return NowShutdown(mainTask: i.mainTask);
    }

    if (!i.sleepLogged) {
      final t = _sinceBoundaryHm(i.targets.sleepHour, i.targets.sleepMinute);
      final m = _sinceBoundary(now);
      if (m >= t) return const NowSleep();
      if (m >= t - 60) {
        return NowWindDown(targetHour: i.targets.sleepHour, targetMinute: i.targets.sleepMinute);
      }
    }

    final allDone = i.liveStatuses.values.every(
      (s) => s != PrayerStatus.due && s != PrayerStatus.missed,
    );
    return NowIdle(next: next, nextAt: nextAt, allDone: allDone);
  }

  /// The wake-up guess from the first open: only one made today, after
  /// Fajr and not in the future; rounded to the nearest 5 minutes (never
  /// before Fajr, never after now).
  static DateTime? detectedWake(
    DateTime? firstOpen, {
    required DateTime fajr,
    required DateTime now,
  }) {
    if (firstOpen == null || firstOpen.isBefore(fajr) || firstOpen.isAfter(now)) return null;
    if (Dates.key(firstOpen) != Dates.key(now)) return null;
    final m = firstOpen.hour * 60 + firstOpen.minute;
    final r = (m + 2) ~/ 5 * 5;
    var at = DateTime(firstOpen.year, firstOpen.month, firstOpen.day, r ~/ 60, r % 60);
    if (at.isBefore(fajr)) at = at.add(const Duration(minutes: 5));
    if (at.isAfter(now)) at = at.subtract(const Duration(minutes: 5));
    return at;
  }

  static (Prayer, DateTime) _next(PrayerWindow w) {
    final i = Prayer.values.indexOf(w.prayer);
    return (Prayer.values[(i + 1) % Prayer.values.length], w.end);
  }

  /// Minutes since the 05:00 logical-day boundary, so 23:30 < 00:15 < 04:00.
  static int _sinceBoundary(DateTime t) => _sinceBoundaryHm(t.hour, t.minute);

  static int _sinceBoundaryHm(int h, int m) =>
      (h * 60 + m - Dates.logicalDayStartHour * 60) % (24 * 60);
}
