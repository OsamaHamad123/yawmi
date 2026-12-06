import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../../roadmap/domain/item_status.dart';
import '../../roadmap/domain/roadmap_item.dart';
import '../domain/item_metrics.dart';
import '../domain/task.dart';
import '../domain/week_log_stats.dart';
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
    this.inactiveCount = 0,
    this.groups = const [],
    this.progress = const {},
    this.tasks = const [],
    this.focus = const [],
    this.review,
    this.stats = WeekLogStats.empty,
    this.checkinWindowOpen = false,
    this.aiReview = AiReviewStatus.hidden,
  });

  /// True only until the first (cache) emit.
  final bool loading;
  final WeekPosition? position;
  final List<Area> activeAreas;

  /// Areas that start in a later phase (one calm line, not a list).
  final int inactiveCount;
  final List<AreaItems> groups;
  final Map<String, ItemStatus> progress;
  final List<Task> tasks;

  /// H1 "تركيز الأسبوع": the items picked last Friday (H6), in order.
  final List<RoadmapItem> focus;
  final WeeklyReview? review;

  /// This week's daily logs, summed (drives the item metrics).
  final WeekLogStats stats;

  /// Thursday evening → Saturday (see `CheckinWindow`).
  final bool checkinWindowOpen;

  /// The "ask Claude for this week's review" button (AI track, step 1).
  final AiReviewStatus aiReview;

  ItemStatus statusOf(String itemId) => progress[itemId] ?? ItemStatus.todo;

  /// Computed progress per mapped item id ("٢٨ من ٣٥").
  Map<String, ItemMetric> get metrics => ItemMetrics.forItems(_items, stats);

  Iterable<RoadmapItem> get _items => groups.expand((g) => g.items);

  int get itemsTotal => _items.length;
  int get itemsDone => _items.where((i) => statusOf(i.id) == ItemStatus.done).length;

  /// Ring denominator: roadmap items of active areas + free tasks.
  int get totalCount => itemsTotal + tasks.length;

  int get doneCount => itemsDone + tasks.where((t) => t.done).length;

  bool get allDone => totalCount > 0 && doneCount == totalCount;

  /// The Friday check-in card shows when the week is live, it is Thursday
  /// evening or later, and nobody (Osama or Claude) reviewed it yet.
  bool get showCheckinCard =>
      (position?.hasStarted ?? false) && checkinWindowOpen && review == null;

  int doneIn(AreaItems g) => g.items.where((i) => statusOf(i.id) == ItemStatus.done).length;

  Area? areaById(String? id) {
    for (final a in activeAreas) {
      if (a.id == id) return a;
    }
    return null;
  }

  WeekState copyWith({
    Map<String, ItemStatus>? progress,
    List<Task>? tasks,
    AiReviewStatus? aiReview,
  }) => WeekState(
    loading: loading,
    position: position,
    activeAreas: activeAreas,
    inactiveCount: inactiveCount,
    groups: groups,
    progress: progress ?? this.progress,
    tasks: tasks ?? this.tasks,
    focus: focus,
    review: review,
    stats: stats,
    checkinWindowOpen: checkinWindowOpen,
    aiReview: aiReview ?? this.aiReview,
  );

  @override
  List<Object?> get props => [
    loading,
    position,
    activeAreas,
    inactiveCount,
    groups,
    progress,
    tasks,
    focus,
    review,
    stats,
    checkinWindowOpen,
    aiReview,
  ];
}

/// The ask-Claude button: hidden (no service, week not started, or Claude
/// already reviewed it), ready, working (sending), requested (queued, the
/// review comes within ~2 hours), or the last try failed.
enum AiReviewStatus {
  hidden,
  ready,
  working,
  requested,
  failed;

  bool get visible => this != hidden;

  /// Shown when the service exists, the week is live and the week's review
  /// isn't Claude's yet (none, or only the user's own check-in).
  static AiReviewStatus initial({
    required bool available,
    required bool started,
    required WeeklyReview? review,
  }) => available && started && review?.writtenBy != 'claude' ? ready : hidden;
}
