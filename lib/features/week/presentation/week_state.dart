import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../../roadmap/domain/item_status.dart';
import '../../roadmap/domain/roadmap_item.dart';
import '../domain/task.dart';
import '../domain/week_plan.dart';
import '../domain/weekly_review.dart';

/// This week's roadmap items of one active area.
class AreaItems extends Equatable {
  const AreaItems({required this.area, required this.items});

  final Area area;
  final List<RoadmapItem> items;

  @override
  List<Object?> get props => [area, items];
}

class WeekState extends Equatable {
  const WeekState({
    this.loading = true,
    this.position,
    this.activeAreas = const [],
    this.groups = const [],
    this.progress = const {},
    this.tasks = const [],
    this.review,
  });

  /// True only until the first (cache) emit.
  final bool loading;
  final WeekPosition? position;
  final List<Area> activeAreas;
  final List<AreaItems> groups;
  final Map<String, ItemStatus> progress;
  final List<Task> tasks;
  final WeeklyReview? review;

  ItemStatus statusOf(String itemId) => progress[itemId] ?? ItemStatus.todo;

  Iterable<RoadmapItem> get _items => groups.expand((g) => g.items);

  /// Ring denominator: roadmap items of active areas + free tasks.
  int get totalCount => _items.length + tasks.length;

  int get doneCount =>
      _items.where((i) => statusOf(i.id) == ItemStatus.done).length +
      tasks.where((t) => t.done).length;

  Area? areaById(String? id) {
    for (final a in activeAreas) {
      if (a.id == id) return a;
    }
    return null;
  }

  WeekState copyWith({Map<String, ItemStatus>? progress, List<Task>? tasks}) => WeekState(
    loading: loading,
    position: position,
    activeAreas: activeAreas,
    groups: groups,
    progress: progress ?? this.progress,
    tasks: tasks ?? this.tasks,
    review: review,
  );

  @override
  List<Object?> get props => [loading, position, activeAreas, groups, progress, tasks, review];
}
