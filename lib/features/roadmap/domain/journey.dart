import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../../../core/program/program_calendar.dart';
import 'item_status.dart';
import 'roadmap_item.dart';

enum StationKind { phase, month }

enum StationTiming { past, current, future }

/// One stop of the 12-month journey: phases 1–3 (4 weeks each), then
/// months 4–12 (4 program weeks each, see [ProgramCalendar.monthForWeek]).
class JourneyStation extends Equatable {
  const JourneyStation({
    required this.kind,
    required this.number,
    required this.firstWeek,
    required this.lastWeek,
  });

  final StationKind kind;

  /// Phase 1–3 or month 4–12.
  final int number;
  final int firstWeek;
  final int lastWeek;

  bool contains(int week) => week >= firstWeek && week <= lastWeek;

  @override
  List<Object?> get props => [kind, number, firstWeek, lastWeek];
}

/// An area's next step: the first open item from the current plan period
/// on. [isNow] = it belongs to this week's / month's items.
class NextStep extends Equatable {
  const NextStep({required this.item, required this.isNow});

  final RoadmapItem item;
  final bool isNow;

  @override
  List<Object?> get props => [item, isNow];
}

/// Pure rules of the Journey view (H4): where am I in the year, and what
/// comes next per area. No Flutter, so it is unit-tested directly.
abstract final class Journey {
  static final List<JourneyStation> stations = List.unmodifiable([
    for (var p = 1; p <= 3; p++)
      JourneyStation(
        kind: StationKind.phase,
        number: p,
        firstWeek: (p - 1) * 4 + 1,
        lastWeek: p * 4,
      ),
    for (var m = ProgramCalendar.firstMonth; m <= ProgramCalendar.lastMonth; m++)
      JourneyStation(
        kind: StationKind.month,
        number: m,
        firstWeek: ProgramCalendar.firstWeekOfMonth(m),
        lastWeek: ProgramCalendar.lastWeekOfMonth(m),
      ),
  ]);

  /// Index of the station holding [week]; past the plan's end it stays on
  /// the last one (month 12), like the Week tab.
  static int currentIndex(int week) {
    if (week < 1) return 0;
    final i = stations.indexWhere((s) => s.contains(week));
    return i == -1 ? stations.length - 1 : i;
  }

  static StationTiming timingOf(int index, int week) {
    final current = currentIndex(week);
    if (index < current) return StationTiming.past;
    if (index == current) return StationTiming.current;
    return StationTiming.future;
  }

  /// 0..1 through the plan (week 1 → 0, end of week 48 → 1).
  static double progress(int week) {
    final total = stations.last.lastWeek;
    return ((week - 1) / total).clamp(0.0, 1.0);
  }

  /// First program week an item belongs to (week items: their week; month
  /// items: the first week of their month; milestones: none).
  static int? startWeekOf(RoadmapItem item) => switch (item.kind) {
    RoadmapKind.week => item.period,
    RoadmapKind.month =>
      item.period == null ? null : ProgramCalendar.firstWeekOfMonth(item.period!),
    RoadmapKind.milestone => null,
  };

  /// The first not-done week/month item of [areaId] from the current plan
  /// period on. Older open items are skipped on purpose: the plan moves on,
  /// and a backlog of missed weeks would be a wall of guilt, not a next step.
  static NextStep? nextStep({
    required List<RoadmapItem> items,
    required String areaId,
    required int week,
    required ItemStatus Function(String id) statusOf,
  }) {
    final w = week < 1 ? 1 : week;
    final month = ProgramCalendar.monthForWeek(w);
    // Weekly items count from this week on, monthly ones from this
    // period's month on (so English's week 13 is "now" only in week 13).
    bool upcoming(RoadmapItem i) => switch (i.kind) {
      RoadmapKind.week => (i.period ?? 0) >= w,
      RoadmapKind.month => (startWeekOf(i) ?? 0) >= ProgramCalendar.periodStartWeek(w),
      RoadmapKind.milestone => false,
    };
    final candidates =
        [
          for (final i in items)
            if (i.areaId == areaId && statusOf(i.id) != ItemStatus.done && upcoming(i)) i,
        ]..sort((a, b) {
          final byWeek = startWeekOf(a)!.compareTo(startWeekOf(b)!);
          if (byWeek != 0) return byWeek;
          final byKind = a.kind.index.compareTo(b.kind.index);
          return byKind != 0 ? byKind : a.sort.compareTo(b.sort);
        });
    if (candidates.isEmpty) return null;
    final first = candidates.first;
    final isNow = switch (first.kind) {
      RoadmapKind.week => first.period == w,
      RoadmapKind.month => month != null && first.period == month,
      RoadmapKind.milestone => false,
    };
    return NextStep(item: first, isNow: isNow);
  }

  /// The area's next milestone: the first not-done one in plan order
  /// (milestones have no period; `sort` follows their timing).
  static RoadmapItem? nextMilestone({
    required List<RoadmapItem> items,
    required String areaId,
    required ItemStatus Function(String id) statusOf,
  }) {
    final open = [
      for (final i in items)
        if (i.areaId == areaId &&
            i.kind == RoadmapKind.milestone &&
            statusOf(i.id) != ItemStatus.done)
          i,
    ]..sort((a, b) => a.sort.compareTo(b.sort));
    return open.firstOrNull;
  }

  /// Inactive areas grouped by the phase they start in, phase order.
  static Map<int, List<Area>> laterByPhase(List<Area> areas, int phase) {
    final map = <int, List<Area>>{};
    for (final a in areas) {
      if (ProgramCalendar.isAreaActive(phase: phase, areaPhaseStart: a.phaseStart)) continue;
      map.putIfAbsent(a.phaseStart, () => []).add(a);
    }
    return Map.fromEntries(map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  /// Areas that join the plan at [phase] (shown on that phase's station).
  static List<Area> startingAt(List<Area> areas, int phase) =>
      areas.where((a) => a.phaseStart == phase).toList();
}
