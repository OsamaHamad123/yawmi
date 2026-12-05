import '../time/local_date.dart';
import '../utils/dates.dart';

/// Pure program-calendar math (see CLAUDE.md → Program logic).
///
/// Kept free of Flutter/Supabase so it is trivially unit-testable.
class ProgramCalendar {
  /// A non-Sunday start is snapped back to its Sunday: weeks must run
  /// Sunday→Saturday, because Claude writes tasks/reviews on `week_start`
  /// = Sunday. (A Tuesday start made those never show up.)
  ProgramCalendar(DateTime programStart) : start = sundayOnOrBefore(programStart);

  /// The Sunday on or before [date] (local midnight).
  static DateTime sundayOnOrBefore(DateTime date) {
    final d = LocalDate.fromDateTime(date);
    // ISO weekday: Mon=1 … Sun=7 → days since Sunday = weekday % 7.
    return d.addDays(-(d.weekday % 7)).toDateTime();
  }

  /// Sunday 2026-12-06 by default.
  static final defaultStart = DateTime(2026, 12, 6);

  final DateTime start;

  /// Raw program week: `floor((date - start) / 7) + 1`. Can be ≤ 0 before
  /// the program starts.
  int rawWeek(DateTime date) {
    final days = Dates.daysBetween(start, date);
    return (days / 7).floor() + 1;
  }

  /// Week clamped to ≥ 1 (before the start we show week 1 as a preview).
  int week(DateTime date) {
    final w = rawWeek(date);
    return w < 1 ? 1 : w;
  }

  bool hasStarted(DateTime date) => rawWeek(date) >= 1;

  /// Weeks 1–4 → 1, 5–8 → 2, 9+ → 3.
  static int phaseForWeek(int week) {
    if (week <= 4) return 1;
    if (week <= 8) return 2;
    return 3;
  }

  int phase(DateTime date) => phaseForWeek(week(date));

  static bool isAreaActive({required int phase, required int areaPhaseStart}) =>
      phase >= areaPhaseStart;

  /// After week 12 the plan switches to monthly items: month 4, 5, … 12.
  /// Returns null while weekly items still apply.
  static int? monthForWeek(int week) {
    if (week <= 12) return null;
    final m = 3 + ((week - 12) / 4).ceil();
    return m > 12 ? 12 : m;
  }

  /// First day (Sunday) of the program week containing [date].
  DateTime weekStart(DateTime date) =>
      Dates.addDays(start, (week(date) - 1) * 7);

  /// First day of a given program week number.
  DateTime startOfWeek(int week) => Dates.addDays(start, (week - 1) * 7);
}
