import '../../../core/utils/dates.dart';
import 'monthly_review.dart';

/// When the monthly review is offered.
///
/// The plans ask for it on the last Friday of the month. Week shows a
/// prompt from that Friday until the month ends (at most 7 days); the
/// review itself is reachable any time, for this month or the previous one.
abstract final class MonthlyReviewSchedule {
  /// The last Friday of [month]'s month.
  static DateTime lastFriday(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0);
    // DateTime.friday == 5; days back from [last] to a Friday.
    return Dates.addDays(last, -((last.weekday - DateTime.friday) % 7));
  }

  /// From the last Friday to the end of the month.
  static bool isInWindow(DateTime today) => !Dates.dateOnly(today).isBefore(lastFriday(today));

  /// The month the review opens on: this month once its last Friday came,
  /// otherwise the previous one (it just ended and has the full numbers),
  /// unless that was before the program started.
  static DateTime defaultMonth(DateTime today, {DateTime? programStart}) {
    final current = MonthlyReview.monthOf(today);
    if (isInWindow(today)) return current;
    final previous = DateTime(today.year, today.month - 1);
    if (programStart != null && previous.isBefore(MonthlyReview.monthOf(programStart))) {
      return current;
    }
    return previous;
  }

  /// The months the page lets you pick: the previous month (if the program
  /// had started by its end) and this month, oldest first.
  static List<DateTime> choices(DateTime today, {DateTime? programStart}) {
    final current = MonthlyReview.monthOf(today);
    final previous = DateTime(today.year, today.month - 1);
    final keepPrevious =
        programStart == null || !previous.isBefore(MonthlyReview.monthOf(programStart));
    return [if (keepPrevious) previous, current];
  }
}
