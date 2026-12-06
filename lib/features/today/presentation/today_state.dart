import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/day_mode.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/time/hijri_date.dart';
import '../../../core/utils/dates.dart';
import '../../ramadan/domain/ramadan_day.dart';
import '../domain/now_suggestion.dart';
import '../domain/prayer_status.dart';

/// Which sleep/wake tile(s) the grid shows (UX §4.2: one contextual tile on
/// the live day, both on a past day where there is no NowCard).
enum SleepWakeSlot { wake, sleep, both }

/// One habit tile on Today, in display order (see [TodayState.tiles]).
enum TodayTile { quran, tarawih, outreach, gym, wake, sleep, focus, english }

class TodayState extends Equatable {
  const TodayState({
    required this.date,
    required this.today,
    required this.day,
    this.prayerTimes,
    this.nextPrayer,
    this.loaded = false,
    this.expenses = const [],
    this.showFocus = false,
    this.showEnglish = false,
    this.programStarted = true,
    this.week = 1,
    this.phase = 1,
    this.refreshing = false,
    this.statuses = const {},
    this.suggestion,
    this.live = true,
    this.sleepWake = SleepWakeSlot.wake,
    this.gymDay = false,
    this.quranTarget = 5,
    this.hijri,
    this.ramadan,
    this.tiles = const [],
    this.quranStep = 1,
    this.focusTarget = 1,
  });

  /// The date being viewed/edited (local, time stripped).
  final DateTime date;

  /// The real calendar today, so the UI can block "next" into the future.
  final DateTime today;
  final DayLog day;

  /// Null only before the first [TodayCubit.load] emit.
  final DayPrayerTimes? prayerTimes;

  /// False only for the constructor placeholder (before `load()`).
  final bool loaded;

  /// Highlighted prayer; only set when [date] is today.
  final Prayer? nextPrayer;

  /// Newest first.
  final List<Expense> expenses;
  final bool showFocus;
  final bool showEnglish;
  final bool programStarted;
  final int week;
  final int phase;
  final bool refreshing;

  /// Pill state per prayer of [date] (on time / late / missed / due / …).
  final Map<Prayer, PrayerStatus> statuses;

  /// NowCard content; null on a past day.
  final NowSuggestion? suggestion;

  /// [date] is the day being lived: the calendar date, or last night's date
  /// between midnight and 05:00. False = editing a past day (banner shown).
  final bool live;
  final SleepWakeSlot sleepWake;
  final bool gymDay;

  /// Daily Quran pages target: the tile is done at this many.
  final int quranTarget;

  /// Hijri date of [date] (F3); null when the Ramadan feature isn't wired.
  final HijriDate? hijri;

  /// Ramadan mode info for [date] (F4); null when the mode is off.
  final RamadanDay? ramadan;

  /// The habit tiles to show, in order: phase / time of day, the per-tile
  /// visibility setting, at most [maxLiveTiles] on the live day.
  final List<TodayTile> tiles;

  /// Pages one Quran tile tap adds: the usual daily amount of the last 7
  /// days (default 1).
  final int quranStep;

  /// Focus sessions planned for the day (FocusRamp by program week).
  final int focusTarget;

  /// The Today budget (UX audit wave B): at most this many tiles on the
  /// live day.
  static const maxLiveTiles = 6;

  /// Plan v3: "تواصلات اليوم X/3".
  static const outreachTarget = 3;

  /// What kind of day [date] is (normal / light / travel / sick / off).
  DayMode get dayMode => day.mode;

  /// Placeholder until `load()` runs (synchronously, from cache).
  factory TodayState.initial(DateTime today) =>
      TodayState(date: today, today: today, day: DayLog.empty('', today));

  bool get isToday => Dates.key(date) == Dates.key(today);
  bool get canGoNext => date.isBefore(today);

  /// Sum per currency (EGP and USD are never mixed).
  Map<Currency, double> get totals {
    final out = <Currency, double>{};
    for (final e in expenses) {
      out[e.currency] = (out[e.currency] ?? 0) + e.amount;
    }
    return out;
  }

  bool logged(Prayer p) => switch (p) {
    Prayer.fajr => day.fajr,
    Prayer.dhuhr => day.dhuhr,
    Prayer.asr => day.asr,
    Prayer.maghrib => day.maghrib,
    Prayer.isha => day.isha,
  };

  TodayState copyWith({
    DateTime? date,
    DateTime? today,
    DayLog? day,
    DayPrayerTimes? prayerTimes,
    Prayer? Function()? nextPrayer,
    bool? loaded,
    List<Expense>? expenses,
    bool? showFocus,
    bool? showEnglish,
    bool? programStarted,
    int? week,
    int? phase,
    bool? refreshing,
    Map<Prayer, PrayerStatus>? statuses,
    NowSuggestion? Function()? suggestion,
    bool? live,
    SleepWakeSlot? sleepWake,
    bool? gymDay,
    int? quranTarget,
    HijriDate? Function()? hijri,
    RamadanDay? Function()? ramadan,
    List<TodayTile>? tiles,
    int? quranStep,
    int? focusTarget,
  }) => TodayState(
    date: date ?? this.date,
    today: today ?? this.today,
    day: day ?? this.day,
    prayerTimes: prayerTimes ?? this.prayerTimes,
    nextPrayer: nextPrayer != null ? nextPrayer() : this.nextPrayer,
    loaded: loaded ?? this.loaded,
    expenses: expenses ?? this.expenses,
    showFocus: showFocus ?? this.showFocus,
    showEnglish: showEnglish ?? this.showEnglish,
    programStarted: programStarted ?? this.programStarted,
    week: week ?? this.week,
    phase: phase ?? this.phase,
    refreshing: refreshing ?? this.refreshing,
    statuses: statuses ?? this.statuses,
    suggestion: suggestion != null ? suggestion() : this.suggestion,
    live: live ?? this.live,
    sleepWake: sleepWake ?? this.sleepWake,
    gymDay: gymDay ?? this.gymDay,
    quranTarget: quranTarget ?? this.quranTarget,
    hijri: hijri != null ? hijri() : this.hijri,
    ramadan: ramadan != null ? ramadan() : this.ramadan,
    tiles: tiles ?? this.tiles,
    quranStep: quranStep ?? this.quranStep,
    focusTarget: focusTarget ?? this.focusTarget,
  );

  @override
  List<Object?> get props => [
    date,
    today,
    day,
    prayerTimes,
    nextPrayer,
    loaded,
    expenses,
    showFocus,
    showEnglish,
    programStarted,
    week,
    phase,
    refreshing,
    statuses,
    suggestion,
    live,
    sleepWake,
    gymDay,
    quranTarget,
    hijri,
    ramadan,
    tiles,
    quranStep,
    focusTarget,
  ];
}
