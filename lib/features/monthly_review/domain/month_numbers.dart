import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/utils/dates.dart';
import '../../money/domain/money_calculator.dart';
import '../../stats/domain/sleep_target.dart';
import '../../weekly_log/domain/weekly_log_models.dart';

/// The numbers of one month for the monthly review (I4). Pure: computed
/// from the cached `days`, `expenses` and `wins` with the same rules as the
/// weekly check-in (M1), so the month is the sum of its weeks.
class MonthNumbers extends Equatable {
  const MonthNumbers({
    required this.month,
    required this.daysCounted,
    required this.prayersDone,
    required this.prayersOnTime,
    required this.fajrDays,
    required this.quranPages,
    required this.quranDays,
    required this.gymDays,
    required this.gymTarget,
    required this.sleepNights,
    required this.sleepOnTarget,
    required this.moneyDays,
    required this.spend,
    required this.spendEgp,
    required this.wins,
  });

  /// [month]: any day of the month. Only days from the program start (or
  /// the 1st) up to [today] (or the month's end) count, so a month in
  /// progress isn't judged on days that haven't come.
  factory MonthNumbers.of({
    required DateTime month,
    required DateTime today,
    required Iterable<DayLog> days,
    Iterable<Expense> expenses = const [],
    Iterable<WinEntry> wins = const [],
    DateTime? programStart,
    double? rate,
    SleepTarget sleepTarget = const SleepTarget(23 * 60),
    int gymDaysPerWeek = 3,
  }) {
    final first = DateTime(month.year, month.month);
    final last = DateTime(month.year, month.month + 1, 0);
    final t = Dates.dateOnly(today);
    var from = first;
    if (programStart != null && Dates.dateOnly(programStart).isAfter(from)) {
      from = Dates.dateOnly(programStart);
    }
    final to = t.isBefore(last) ? t : last;
    bool inRange(DateTime d) => !d.isBefore(from) && !d.isAfter(to);
    final counted = to.isBefore(from) ? 0 : Dates.daysBetween(from, to) + 1;

    final logs = [
      for (final d in days)
        if (inRange(Dates.dateOnly(d.date))) d,
    ];
    var onTime = 0;
    var sleepNights = 0, sleepOk = 0;
    for (final d in logs) {
      final flags = {
        'fajr': d.fajr,
        'dhuhr': d.dhuhr,
        'asr': d.asr,
        'maghrib': d.maghrib,
        'isha': d.isha,
      };
      onTime += flags.entries.where((e) => e.value && !d.latePrayers.contains(e.key)).length;
      final ok = sleepTarget.onTarget(d.sleepAt);
      if (ok != null) {
        sleepNights++;
        if (ok) sleepOk++;
      }
    }

    var spend = const CurrencyAmounts();
    final moneyDays = <String>{};
    for (final e in expenses) {
      if (!inRange(Dates.dateOnly(e.date))) continue;
      moneyDays.add(Dates.key(e.date));
      if (!e.isWork) spend = spend.add(e.amount, e.currency);
    }
    final egp = rate != null ? spend.egp + spend.usd * rate : (spend.usd == 0 ? spend.egp : null);

    return MonthNumbers(
      month: first,
      daysCounted: counted,
      prayersDone: logs.fold(0, (s, d) => s + d.prayersDone),
      prayersOnTime: onTime,
      fajrDays: logs.where((d) => d.fajr).length,
      quranPages: logs.fold(0, (s, d) => s + d.quranPages),
      quranDays: logs.where((d) => d.quranPages > 0).length,
      gymDays: logs.where((d) => d.gym).length,
      gymTarget: (counted / 7 * gymDaysPerWeek).round(),
      sleepNights: sleepNights,
      sleepOnTarget: sleepOk,
      moneyDays: moneyDays.length,
      spend: spend,
      spendEgp: egp,
      // A win belongs to the month its week started in.
      wins: wins.where((w) => inRange(Dates.dateOnly(w.weekStart))).length,
    );
  }

  /// First day of the month.
  final DateTime month;

  /// Days that count (program days of the month up to today).
  final int daysCounted;
  final int prayersDone;

  /// Logged and not marked late.
  final int prayersOnTime;
  final int fajrDays;
  final int quranPages;
  final int quranDays;
  final int gymDays;

  /// Weekly gym target scaled to [daysCounted].
  final int gymTarget;

  /// Nights with a logged bedtime, and how many were on target.
  final int sleepNights;
  final int sleepOnTarget;

  /// Days with at least one expense logged (personal or work).
  final int moneyDays;

  /// Personal spend (work expenses left out, like the Money tab).
  final CurrencyAmounts spend;

  /// [spend] in EGP; null when USD was spent and there is no rate.
  final double? spendEgp;

  /// Wins typed in the check-ins of weeks starting this month.
  final int wins;

  int get prayersPossible => daysCounted * 5;

  /// Nothing logged at all: the page shows a calm line instead of zeros.
  bool get isEmpty =>
      prayersDone == 0 &&
      quranPages == 0 &&
      gymDays == 0 &&
      sleepNights == 0 &&
      moneyDays == 0 &&
      wins == 0;

  @override
  List<Object?> get props => [
    month,
    daysCounted,
    prayersDone,
    prayersOnTime,
    fajrDays,
    quranPages,
    quranDays,
    gymDays,
    gymTarget,
    sleepNights,
    sleepOnTarget,
    moneyDays,
    spend,
    spendEgp,
    wins,
  ];
}
