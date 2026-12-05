import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';

/// A "comeback week" (02-features D3): for 7 days from [startedOn] the
/// targets are halved ("نص الكمية لمدة أسبوع", as the plans say).
class ComebackWeek extends Equatable {
  const ComebackWeek(this.startedOn);

  final DateTime startedOn;

  static const length = 7;

  int _day(DateTime today) => Dates.daysBetween(startedOn, Dates.dateOnly(today));

  bool isActive(DateTime today) {
    final d = _day(today);
    return d >= 0 && d < length;
  }

  /// Days left including today (7 on the first day, 1 on the last).
  int daysLeft(DateTime today) => isActive(today) ? length - _day(today) : 0;

  /// Half of [target], rounded up, never below 1 unless the target is 0
  /// ("rest" stays rest): 5 pages → 3, 3 gym days → 2, 1 → 1.
  static int half(int target) => target <= 0 ? 0 : (target + 1) ~/ 2;

  @override
  List<Object?> get props => [startedOn];
}

/// "Welcome back" after a quiet stretch.
class ComebackOffer extends Equatable {
  const ComebackOffer({required this.lastLoggedOn, required this.quietDays});

  /// The last day anything was logged (the offer is answered once per gap,
  /// keyed by this date).
  final DateTime lastLoggedOn;

  /// Whole days with nothing logged between [lastLoggedOn] and today.
  final int quietDays;

  @override
  List<Object?> get props => [lastLoggedOn, quietDays];
}

/// Pure comeback rules (unit-tested): no IO, no clock.
abstract final class ComebackDetector {
  /// This many empty days in a row (or more) earn the welcome.
  static const minQuietDays = 3;

  /// The last day before [today] with anything logged (a touched `days`
  /// row or an expense), or null when the user never logged anything.
  static DateTime? lastLoggedBefore({
    required Iterable<DayLog> days,
    required Iterable<DateTime> expenseDates,
    required DateTime today,
  }) {
    final t = Dates.dateOnly(today);
    DateTime? last;
    void consider(DateTime d) {
      final date = Dates.dateOnly(d);
      if (!date.isBefore(t)) return;
      if (last == null || date.isAfter(last!)) last = date;
    }

    for (final d in days) {
      if (!d.isUntouched) consider(d.date);
    }
    expenseDates.forEach(consider);
    return last;
  }

  /// The offer to show today, or null. [answeredFor] = the last-logged date
  /// whose gap was already answered (accepted or declined); an active
  /// comeback week never shows another offer.
  static ComebackOffer? offer({
    required DateTime? lastLoggedOn,
    required DateTime today,
    String? answeredFor,
    ComebackWeek? week,
  }) {
    if (lastLoggedOn == null) return null; // a new user isn't "back"
    if (week != null && week.isActive(today)) return null;
    if (answeredFor == Dates.key(lastLoggedOn)) return null;
    final quiet = Dates.daysBetween(lastLoggedOn, Dates.dateOnly(today)) - 1;
    if (quiet < minQuietDays) return null;
    return ComebackOffer(lastLoggedOn: lastLoggedOn, quietDays: quiet);
  }
}
