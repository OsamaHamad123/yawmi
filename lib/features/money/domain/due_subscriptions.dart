import '../../../core/utils/dates.dart';
import 'recurring_expense.dart';

/// When a subscription is due and whether Money should ask about it (J7).
/// Pure: no clock, no IO.
abstract final class DueSubscriptions {
  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

  /// This month's due day of [r]: its day of month, or the last day of a
  /// shorter month (a "31st" subscription is due on Feb 28).
  static DateTime dueDate(RecurringExpense r, DateTime today) {
    final last = DateTime(today.year, today.month + 1, 0).day;
    final day = r.dayOfMonth.clamp(1, last);
    return DateTime(today.year, today.month, day);
  }

  /// Due = its day has come this month and it wasn't logged (or skipped)
  /// for this month yet. A missed month is not carried over: each month
  /// asks once, on/after its day.
  static bool isDue(RecurringExpense r, DateTime today) {
    final day = Dates.dateOnly(today);
    if (day.isBefore(dueDate(r, day))) return false;
    final last = r.lastLoggedMonth;
    return last == null || last.isBefore(monthStart(day));
  }

  /// The due ones, by due day then name.
  static List<RecurringExpense> due(
    Iterable<RecurringExpense> all,
    DateTime today,
  ) => all.where((r) => isDue(r, today)).toList()
    ..sort((a, b) {
      final byDay = a.dayOfMonth.compareTo(b.dayOfMonth);
      return byDay != 0 ? byDay : a.name.compareTo(b.name);
    });
}
