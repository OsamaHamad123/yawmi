import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../../../core/program/program_calendar.dart';
import '../../week/domain/week_plan.dart';
import '../domain/item_status.dart';
import '../domain/roadmap_item.dart';

/// One row of the roadmap list.
class AreaSummary extends Equatable {
  const AreaSummary({
    required this.area,
    required this.total,
    required this.done,
    required this.active,
    this.weekTotal = 0,
    this.weekDone = 0,
  });

  final Area area;
  final int total;
  final int done;
  final bool active;

  /// This program week's items of the area (what the list shows first).
  final int weekTotal;
  final int weekDone;

  double get ratio => total == 0 ? 0 : done / total;
  double get weekRatio => weekTotal == 0 ? 0 : weekDone / weekTotal;

  /// First program week of the area's phase (phase 2 → week 5).
  int get startWeek => firstWeekOfPhase(area.phaseStart);

  static int firstWeekOfPhase(int phase) => (phase - 1) * 4 + 1;

  @override
  List<Object?> get props => [area, total, done, active, weekTotal, weekDone];
}

class RoadmapState extends Equatable {
  const RoadmapState({
    this.loading = true,
    this.week = 1,
    this.phase = 1,
    this.started = true,
    this.programStart,
    this.areas = const [],
    this.items = const [],
    this.progress = const {},
  });

  final bool loading;

  /// Current program week (to highlight it in the area timeline).
  final int week;
  final int phase;

  /// False before program_start: the Journey reads as a calm preview.
  final bool started;

  /// Sunday of week 1 (for the station dates). Null only in bare test states.
  final DateTime? programStart;
  final List<Area> areas;
  final List<RoadmapItem> items;
  final Map<String, ItemStatus> progress;

  ItemStatus statusOf(String itemId) => progress[itemId] ?? ItemStatus.todo;

  Area? area(String id) {
    for (final a in areas) {
      if (a.id == id) return a;
    }
    return null;
  }

  bool isActive(Area area) =>
      ProgramCalendar.isAreaActive(phase: phase, areaPhaseStart: area.phaseStart);

  List<AreaSummary> get summaries {
    final thisWeek = WeekPlan.itemsForWeek(items, week);
    int doneIn(Iterable<RoadmapItem> list) =>
        list.where((i) => statusOf(i.id) == ItemStatus.done).length;
    return [
      for (final a in areas)
        () {
          final own = items.where((i) => i.areaId == a.id);
          final ownWeek = thisWeek.where((i) => i.areaId == a.id);
          return AreaSummary(
            area: a,
            total: own.length,
            done: doneIn(own),
            active: isActive(a),
            weekTotal: ownWeek.length,
            weekDone: doneIn(ownWeek),
          );
        }(),
    ];
  }

  List<AreaSummary> get activeSummaries => summaries.where((s) => s.active).toList();
  List<AreaSummary> get laterSummaries => summaries.where((s) => !s.active).toList();

  List<RoadmapItem> itemsOf(String areaId, RoadmapKind kind) =>
      items.where((i) => i.areaId == areaId && i.kind == kind).toList();

  /// Items of [kind] grouped by period, in period order.
  Map<int, List<RoadmapItem>> byPeriod(String areaId, RoadmapKind kind) {
    final map = <int, List<RoadmapItem>>{};
    for (final i in itemsOf(areaId, kind)) {
      map.putIfAbsent(i.period ?? 0, () => []).add(i);
    }
    return Map.fromEntries(map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  RoadmapState copyWith({Map<String, ItemStatus>? progress}) => RoadmapState(
    loading: loading,
    week: week,
    phase: phase,
    started: started,
    programStart: programStart,
    areas: areas,
    items: items,
    progress: progress ?? this.progress,
  );

  @override
  List<Object?> get props => [loading, week, phase, started, programStart, areas, items, progress];
}
