import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';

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
  }) =>
      TodayState(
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
      ];
}
