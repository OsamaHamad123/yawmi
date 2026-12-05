import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';

/// What a prayer pill shows (UX 03 §4.2). Pure data: the UI maps it to
/// `DsPrayerState`.
enum PrayerStatus {
  /// Its time hasn't come yet.
  upcoming,

  /// Its time is in now and it isn't logged.
  due,

  /// The next prayer started and this one wasn't logged.
  missed,

  /// Logged before the next prayer started (or marked "on time").
  doneOnTime,

  /// Logged after the next prayer started (or marked "late").
  doneLate;

  bool get isDone => this == doneOnTime || this == doneLate;
}

/// A prayer's time window: from its adhan to the next prayer's adhan.
/// Isha's window ends at the next day's Fajr, so Isha at 00:30 is still due
/// (not missed) and belongs to the previous date.
class PrayerWindow {
  const PrayerWindow({
    required this.date,
    required this.prayer,
    required this.start,
    required this.end,
  });

  /// The date whose `days` row this prayer belongs to.
  final DateTime date;
  final Prayer prayer;
  final DateTime start;
  final DateTime end;

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  @override
  String toString() => 'PrayerWindow(${Dates.key(date)} ${prayer.name})';
}

/// Pure prayer-timing rules. Every function takes `now`, so tests can be
/// 04:00, 14:00 or 00:30 without a fake clock.
abstract final class PrayerTiming {
  /// Window of [p] on [times].date; [nextFajr] is the next day's Fajr.
  static PrayerWindow window(Prayer p, DayPrayerTimes times, DateTime nextFajr) {
    final i = Prayer.values.indexOf(p);
    final end = i == Prayer.values.length - 1
        ? nextFajr
        : times[Prayer.values[i + 1]];
    return PrayerWindow(
      date: Dates.dateOnly(times.date),
      prayer: p,
      start: times[p],
      end: end,
    );
  }

  /// "Late" = logged once the window had already closed.
  static bool isLate(Prayer p, DayPrayerTimes times, DateTime nextFajr, DateTime now) =>
      !now.isBefore(window(p, times, nextFajr).end);

  static PrayerStatus status({
    required Prayer prayer,
    required DayPrayerTimes times,
    required DateTime nextFajr,
    required DateTime now,
    required bool logged,
    bool late = false,
  }) {
    if (logged) return late ? PrayerStatus.doneLate : PrayerStatus.doneOnTime;
    final w = window(prayer, times, nextFajr);
    if (now.isBefore(w.start)) return PrayerStatus.upcoming;
    if (now.isBefore(w.end)) return PrayerStatus.due;
    return PrayerStatus.missed;
  }

  /// Status of all five prayers of one day.
  static Map<Prayer, PrayerStatus> statuses({
    required DayPrayerTimes times,
    required DateTime nextFajr,
    required DateTime now,
    required Set<Prayer> logged,
    Set<Prayer> late = const {},
  }) => {
    for (final p in Prayer.values)
      p: status(
        prayer: p,
        times: times,
        nextFajr: nextFajr,
        now: now,
        logged: logged.contains(p),
        late: late.contains(p),
      ),
  };

  /// The prayer whose window contains [now]: before today's Fajr that is
  /// yesterday's Isha. [yesterday] and [today] are the calendar days around
  /// [now]; [tomorrowFajr] closes today's Isha.
  static PrayerWindow current({
    required DateTime now,
    required DayPrayerTimes yesterday,
    required DayPrayerTimes today,
    required DateTime tomorrowFajr,
  }) {
    if (now.isBefore(today[Prayer.fajr])) {
      return window(Prayer.isha, yesterday, today[Prayer.fajr]);
    }
    var p = Prayer.fajr;
    for (final candidate in Prayer.values) {
      if (!now.isBefore(today[candidate])) p = candidate;
    }
    return window(p, today, tomorrowFajr);
  }

  /// The most recent occurrence of [p] that already started (today's if its
  /// adhan passed, else yesterday's). Used when a shortcut says "I prayed
  /// Isha" at 00:30, or "I prayed Fajr" before today's Fajr (= yesterday's
  /// is the only one that started; logging it there is the honest choice).
  static PrayerWindow latest({
    required Prayer prayer,
    required DateTime now,
    required DayPrayerTimes yesterday,
    required DayPrayerTimes today,
    required DateTime tomorrowFajr,
  }) {
    final w = window(prayer, today, tomorrowFajr);
    if (!now.isBefore(w.start)) return w;
    return window(prayer, yesterday, today[Prayer.fajr]);
  }
}

/// The DayLog columns as a set (the cubit reads it from `DayLog`).
Set<Prayer> loggedPrayers({
  required bool fajr,
  required bool dhuhr,
  required bool asr,
  required bool maghrib,
  required bool isha,
}) => {
  if (fajr) Prayer.fajr,
  if (dhuhr) Prayer.dhuhr,
  if (asr) Prayer.asr,
  if (maghrib) Prayer.maghrib,
  if (isha) Prayer.isha,
};
