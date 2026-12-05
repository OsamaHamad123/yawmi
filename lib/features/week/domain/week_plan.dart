import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../../../core/program/program_calendar.dart';
import '../../roadmap/domain/roadmap_item.dart';

/// Where "today" sits in the program. Pure, so the cubit, the notification
/// counter and the tests all share the same rules.
class WeekPosition extends Equatable {
  const WeekPosition({
    required this.week,
    required this.phase,
    required this.weekStart,
    required this.hasStarted,
    required this.programStart,
  });

  factory WeekPosition.of(ProgramCalendar calendar, DateTime today) {
    final week = calendar.week(today);
    return WeekPosition(
      week: week,
      phase: ProgramCalendar.phaseForWeek(week),
      weekStart: calendar.weekStart(today),
      hasStarted: calendar.hasStarted(today),
      programStart: calendar.start,
    );
  }

  final int week;
  final int phase;

  /// Sunday of the current program week (key for tasks + reviews).
  final DateTime weekStart;
  final bool hasStarted;
  final DateTime programStart;

  /// Month items replace weekly ones after week 12.
  int? get month => ProgramCalendar.monthForWeek(week);

  @override
  List<Object?> get props => [week, phase, weekStart, hasStarted, programStart];
}

/// Pure rules for "what is on my plate this week".
abstract final class WeekPlan {
  static List<Area> activeAreas(List<Area> areas, int phase) => areas
      .where((a) => ProgramCalendar.isAreaActive(phase: phase, areaPhaseStart: a.phaseStart))
      .toList();

  /// Items of [week]: weekly items with `period == week`, plus — after week
  /// 12 — the monthly items of the matching month. We keep weekly items too
  /// because one plan (English) has a week-13 item that would otherwise
  /// never be shown.
  static List<RoadmapItem> itemsForWeek(List<RoadmapItem> items, int week) {
    final month = ProgramCalendar.monthForWeek(week);
    return items
        .where(
          (i) =>
              (i.kind == RoadmapKind.week && i.period == week) ||
              (month != null && i.kind == RoadmapKind.month && i.period == month),
        )
        .toList();
  }

  /// H1: the roadmap items behind the weekly focus [ids], in the order
  /// picked. Unknown ids (an item removed from the plan) are skipped.
  static List<RoadmapItem> focusItems(List<RoadmapItem> items, List<String>? ids) {
    if (ids == null || ids.isEmpty) return const [];
    final byId = {for (final i in items) i.id: i};
    return [for (final id in ids) ?byId[id]];
  }
}
