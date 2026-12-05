import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../stats/domain/sleep_target.dart';

/// How complete one logged day was, 0..1.
///
/// Decision: the daily core only: the 5 prayers + Quran (≥ 1 page) + bed
/// on target, 7 units. Gym is left out on purpose: it is 3 days a week, so
/// counting it daily would make every rest day look like a gap.
abstract final class DayCompleteness {
  static const units = 7;

  /// Null when nothing was logged that day (an empty cell, not a "0").
  static double? of(DayLog? d, SleepTarget target) {
    if (d == null || d.isUntouched) return null;
    var done = d.prayersDone;
    if (d.quranPages > 0) done++;
    if (target.onTarget(d.sleepAt) ?? false) done++;
    return done / units;
  }

  /// 0..4 color steps (0 = logged but none of the core).
  static int level(double score) {
    if (score <= 0) return 0;
    return (score * 4).ceil().clamp(1, 4);
  }
}

/// One square of the grid.
class HeatCell extends Equatable {
  const HeatCell({required this.date, this.level, this.log, this.future = false});

  final DateTime date;

  /// 0..4, null = nothing logged.
  final int? level;
  final DayLog? log;

  /// After today: drawn as an outline only.
  final bool future;

  @override
  List<Object?> get props => [date, level, log, future];
}

/// The program year as a GitHub-style grid: [weeks] columns of 7 days,
/// Sunday on top (program weeks start on Sunday), column 0 = program week
/// 1 (or week 53, 105… in later years).
class HeatmapYear extends Equatable {
  const HeatmapYear({required this.start, required this.cells, required this.today});

  /// The program year containing [today] (the first one before the start).
  factory HeatmapYear.of({
    required DateTime programStart,
    required DateTime today,
    required Iterable<DayLog> days,
    SleepTarget sleepTarget = const SleepTarget(23 * 60),
  }) {
    final t = Dates.dateOnly(today);
    final start = yearStart(programStart, t);
    final byKey = {for (final d in days) Dates.key(d.date): d};
    final cells = <HeatCell>[];
    for (var i = 0; i < weeks * 7; i++) {
      final date = Dates.addDays(start, i);
      if (date.isAfter(t)) {
        cells.add(HeatCell(date: date, future: true));
        continue;
      }
      final log = byKey[Dates.key(date)];
      final score = DayCompleteness.of(log, sleepTarget);
      cells.add(
        HeatCell(
          date: date,
          log: score == null ? null : log,
          level: score == null ? null : DayCompleteness.level(score),
        ),
      );
    }
    return HeatmapYear(start: start, cells: cells, today: t);
  }

  static const weeks = 52;

  /// Sunday that starts the program year containing [today].
  static DateTime yearStart(DateTime programStart, DateTime today) {
    final first = ProgramCalendar(programStart).start;
    final since = Dates.daysBetween(first, today);
    final year = since < 0 ? 0 : since ~/ (weeks * 7);
    return Dates.addDays(first, year * weeks * 7);
  }

  final DateTime start;
  final DateTime today;

  /// weeks × 7, by date: index = column * 7 + row.
  final List<HeatCell> cells;

  DateTime get end => Dates.addDays(start, weeks * 7 - 1);

  int get loggedDays => cells.where((c) => c.level != null).length;

  /// Column of [today] (clamped to the grid).
  int get todayColumn => (Dates.daysBetween(start, today) ~/ 7).clamp(0, weeks - 1);

  HeatCell? cellAt(int column, int row) {
    if (column < 0 || column >= weeks || row < 0 || row > 6) return null;
    return cells[column * 7 + row];
  }

  /// Columns where a month label goes: the first column, then every
  /// column that holds the 1st of a month. Value = that month (1..12).
  Map<int, int> get monthLabels {
    final out = <int, int>{0: start.month};
    for (var c = 1; c < weeks; c++) {
      for (var r = 0; r < 7; r++) {
        final d = cells[c * 7 + r].date;
        if (d.day == 1) out[c] = d.month;
      }
    }
    // A month name is ~3 columns wide: if the next month starts within 2
    // columns of the grid's start, its label wins.
    if (out.containsKey(1) || out.containsKey(2)) out.remove(0);
    return out;
  }

  @override
  List<Object?> get props => [start, today, cells];
}
