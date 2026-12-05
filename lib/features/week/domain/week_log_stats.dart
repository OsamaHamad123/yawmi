import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';

/// What the daily logs of one program week add up to. Pure: built from the
/// cached `days` rows, shared by the Week item metrics and the check-in.
class WeekLogStats extends Equatable {
  const WeekLogStats({
    required this.daysElapsed,
    required this.prayersDone,
    required this.fajrDays,
    required this.quranPages,
    required this.quranDays,
    required this.gymSessions,
    required this.bedtimes,
    required this.neverMissedQuranTwice,
    required this.neverMissedPrayersTwice,
  });

  /// [logs] may hold any dates; only `weekStart..weekStart+6` that are not
  /// after [today] count ("elapsed" days, so Friday's denominator is 30,
  /// not 35, and the future isn't counted as missed).
  factory WeekLogStats.of({
    required DateTime weekStart,
    required DateTime today,
    required Iterable<DayLog> logs,
  }) {
    final start = Dates.dateOnly(weekStart);
    final byKey = {for (final l in logs) Dates.key(l.date): l};
    final days = <DayLog?>[];
    for (var i = 0; i < 7; i++) {
      final d = Dates.addDays(start, i);
      if (d.isAfter(Dates.dateOnly(today))) break;
      days.add(byKey[Dates.key(d)]);
    }
    final present = days.whereType<DayLog>();
    return WeekLogStats(
      daysElapsed: days.length,
      prayersDone: present.fold(0, (s, d) => s + d.prayersDone),
      fajrDays: present.where((d) => d.fajr).length,
      quranPages: present.fold(0, (s, d) => s + d.quranPages),
      quranDays: present.where((d) => d.quranPages > 0).length,
      gymSessions: present.where((d) => d.gym).length,
      bedtimes: [for (final d in present) ?bedtimeMinutes(d.sleepAt)],
      neverMissedQuranTwice: _neverMissedTwice([for (final d in days) (d?.quranPages ?? 0) > 0]),
      neverMissedPrayersTwice: _neverMissedTwice([for (final d in days) (d?.prayersDone ?? 0) > 0]),
    );
  }

  static const empty = WeekLogStats(
    daysElapsed: 0,
    prayersDone: 0,
    fajrDays: 0,
    quranPages: 0,
    quranDays: 0,
    gymSessions: 0,
    bedtimes: [],
    neverMissedQuranTwice: false,
    neverMissedPrayersTwice: false,
  );

  final int daysElapsed;
  final int prayersDone;
  final int fajrDays;
  final int quranPages;
  final int quranDays;
  final int gymSessions;

  /// Bedtimes of the logged nights as minutes on a night axis (see
  /// [bedtimeMinutes]).
  final List<int> bedtimes;

  /// "ما يفوت مرتين": true when the habit was done at least once and never
  /// skipped two days in a row. A gentler signal than a streak that resets.
  final bool neverMissedQuranTwice;
  final bool neverMissedPrayersTwice;

  int get prayersPossible => daysElapsed * 5;

  /// Average bedtime on the night axis, or null with no logged night.
  int? get averageBedtime =>
      bedtimes.isEmpty ? null : (bedtimes.reduce((a, b) => a + b) / bedtimes.length).round();

  /// Nights that went to bed at or before [targetMinutes] (night axis).
  int nightsBy(int targetMinutes) => bedtimes.where((m) => m <= targetMinutes).length;

  /// `HH:mm[:ss]` → minutes where times after midnight continue past 24:00
  /// (01:30 → 25:30 = 1530), so 23:30 < 01:00 compares the way bedtimes do.
  /// Times between 12:00 and 23:59 stay as they are.
  static int? bedtimeMinutes(String? time) {
    final t = Dates.parseTime(time);
    if (t == null) return null;
    final m = t.hour * 60 + t.minute;
    return t.hour < 12 ? m + 24 * 60 : m;
  }

  /// Night-axis minutes → `(hour, minute)` on a normal clock.
  static ({int hour, int minute}) clockOf(int nightMinutes) {
    final m = nightMinutes % (24 * 60);
    return (hour: m ~/ 60, minute: m % 60);
  }

  static bool _neverMissedTwice(List<bool> done) {
    if (!done.contains(true)) return false;
    for (var i = 1; i < done.length; i++) {
      if (!done[i] && !done[i - 1]) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [
    daysElapsed,
    prayersDone,
    fajrDays,
    quranPages,
    quranDays,
    gymSessions,
    bedtimes,
    neverMissedQuranTwice,
    neverMissedPrayersTwice,
  ];
}
