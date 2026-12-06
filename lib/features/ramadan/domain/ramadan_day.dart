import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../today/domain/now_suggestion.dart';
import 'ramadan_prefs.dart';

/// What Today shows for one Ramadan date: suhoor ends at Fajr, iftar is at
/// Maghrib (both from the prayer-times service), the day's Quran target and
/// when the gym window opens.
class RamadanDay extends Equatable {
  const RamadanDay({
    required this.dayOfMonth,
    required this.suhoorEnds,
    required this.iftar,
    required this.gymFrom,
    required this.quranTarget,
  });

  /// 1..30, or null when the mode is forced on outside the Hijri month.
  final int? dayOfMonth;
  final DateTime suhoorEnds;
  final DateTime iftar;
  final DateTime gymFrom;

  /// Pages per day; 0 = no special target.
  final int quranTarget;

  @override
  List<Object?> get props => [dayOfMonth, suhoorEnds, iftar, gymFrom, quranTarget];
}

/// The Ramadan adjustments from the plans (roadmaps/01 weeks 9-12 and the
/// Ramadan note of roadmaps/02). Pure, so the cubit and tests share it.
abstract final class RamadanRules {
  /// "الجيم بعد الفطار بساعة ونص" (roadmaps/02): eat, digest, then train.
  static const gymAfterIftar = Duration(minutes: 90);

  /// "نوم بدري بعد التراويح ~11:00 → سحور وفجر" (roadmaps/02): the night
  /// is split by suhoor, so the first sleep is fixed at 23:00 whatever the
  /// normal target is; the wind-down card follows it (an hour before).
  static const sleepHour = 23;
  static const sleepMinute = 0;

  /// Null when Ramadan mode is off on [date].
  static RamadanDay? dayOf(DateTime date, DayPrayerTimes times, RamadanPrefs prefs) {
    if (!prefs.isOn(date)) return null;
    final hijri = prefs.hijriOf(date);
    final iftar = times[Prayer.maghrib];
    return RamadanDay(
      dayOfMonth: hijri.isRamadan ? hijri.day : null,
      suhoorEnds: times[Prayer.fajr],
      iftar: iftar,
      gymFrom: iftar.add(gymAfterIftar),
      quranTarget: prefs.quranTarget,
    );
  }

  /// [base] with the Ramadan sleep target and the gym moved after iftar
  /// (gym days stay the same: fewer, lighter sessions are the user's call).
  static TodayTargets targets(TodayTargets base) => TodayTargets(
    gymWeekdays: base.gymWeekdays,
    // Equal to today's default, but must not follow it if that changes (A5).
    // ignore: avoid_redundant_argument_values
    sleepHour: sleepHour,
    // ignore: avoid_redundant_argument_values
    sleepMinute: sleepMinute,
    gymAfterMaghrib: gymAfterIftar,
    quranPages: base.quranPages,
  );
}
