import 'package:equatable/equatable.dart';

import '../../roadmap/domain/roadmap_item.dart';
import 'week_log_stats.dart';

/// Which daily log a roadmap item can be measured by.
enum ItemMetricKind { prayers, quranPages, gym, sleepBy }

/// How one roadmap item maps to the daily logs.
class ItemMetricRule extends Equatable {
  const ItemMetricRule(this.kind, this.target, {required this.titleHint, this.bedtime});

  final ItemMetricKind kind;

  /// Weekly target, taken from the item's own "علامة الإنجاز".
  final int target;

  /// A word the item's title must contain. A safety net: if the seed is ever
  /// re-ordered and the key points at another item, we show no metric
  /// rather than a wrong one.
  final String titleHint;

  /// For [ItemMetricKind.sleepBy]: latest bedtime that counts, on the night
  /// axis of [WeekLogStats.bedtimeMinutes] (01:15 → 25*60+15).
  final int? bedtime;

  @override
  List<Object?> get props => [kind, target, titleHint, bedtime];
}

/// Computed progress of one item this week ("٢٨ من ٣٥").
class ItemMetric extends Equatable {
  const ItemMetric(this.kind, this.value, this.target);

  final ItemMetricKind kind;
  final int value;
  final int target;

  double get ratio => target == 0 ? 0 : (value / target).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [kind, value, target];
}

/// item → metric table.
///
/// Decision: keyed by the item's seed coordinates `area:kind:period:sort`,
/// not by uuid and not by keywords. Item ids are `gen_random_uuid()` on the
/// server (unknown at build time, different per environment), and matching
/// "قرآن" in any title would wrongly measure "خشوع: فهم الفاتحة"-style
/// items. Seed coordinates are stable and explicit; [ItemMetricRule.titleHint]
/// guards against a re-seed shifting them. Unknown items fall back to the
/// manual 3-state status only. The metric is a hint; the status stays manual.
abstract final class ItemMetrics {
  static int _night(int hour, int minute) => (hour < 12 ? hour + 24 : hour) * 60 + minute;

  static final Map<String, ItemMetricRule> rules = {
    // Religion: prayers on time, Quran pages.
    'religion:week:1:1': const ItemMetricRule(ItemMetricKind.prayers, 35, titleHint: 'الصلوات'),
    'religion:week:1:2': const ItemMetricRule(ItemMetricKind.quranPages, 7, titleHint: 'قرآن'),
    'religion:week:3:5': const ItemMetricRule(ItemMetricKind.quranPages, 14, titleHint: 'القرآن'),
    'religion:week:8:15': const ItemMetricRule(ItemMetricKind.quranPages, 21, titleHint: 'قرآن'),
    'religion:week:10:19': const ItemMetricRule(ItemMetricKind.quranPages, 70, titleHint: 'صفحات'),
    'religion:week:2:3': ItemMetricRule(
      ItemMetricKind.sleepBy,
      5,
      titleHint: 'النوم',
      bedtime: _night(1, 45),
    ),
    // Health: the bedtime ramp (target + the plan's 15-min grace), gym.
    'health:week:1:1': ItemMetricRule(
      ItemMetricKind.sleepBy,
      5,
      titleHint: 'نوم',
      bedtime: _night(1, 15),
    ),
    'health:week:2:4': ItemMetricRule(
      ItemMetricKind.sleepBy,
      5,
      titleHint: 'نوم',
      bedtime: _night(0, 30),
    ),
    'health:week:3:7': ItemMetricRule(
      ItemMetricKind.sleepBy,
      5,
      titleHint: 'نوم',
      bedtime: _night(23, 45),
    ),
    'health:week:4:10': ItemMetricRule(
      ItemMetricKind.sleepBy,
      5,
      titleHint: 'نوم',
      bedtime: _night(23, 15),
    ),
    'health:week:1:3': const ItemMetricRule(ItemMetricKind.gym, 1, titleHint: 'الجيم'),
    'health:week:5:13': const ItemMetricRule(ItemMetricKind.gym, 3, titleHint: 'الجيم'),
    'health:week:6:16': const ItemMetricRule(ItemMetricKind.gym, 3, titleHint: 'الجيم'),
    'health:week:7:19': const ItemMetricRule(ItemMetricKind.gym, 3, titleHint: 'الجيم'),
    'health:week:8:22': const ItemMetricRule(ItemMetricKind.gym, 3, titleHint: 'الجيم'),
  };

  static String keyOf(RoadmapItem i) => '${i.areaId}:${i.kind.name}:${i.period}:${i.sort}';

  /// The rule for [item], or null (manual status only).
  static ItemMetricRule? ruleFor(RoadmapItem item) {
    final rule = rules[keyOf(item)];
    if (rule == null || !item.title.contains(rule.titleHint)) return null;
    return rule;
  }

  /// This week's computed progress of [item], or null when unmapped.
  static ItemMetric? of(RoadmapItem item, WeekLogStats stats) {
    final rule = ruleFor(item);
    if (rule == null) return null;
    final value = switch (rule.kind) {
      ItemMetricKind.prayers => stats.prayersDone,
      ItemMetricKind.quranPages => stats.quranPages,
      ItemMetricKind.gym => stats.gymSessions,
      ItemMetricKind.sleepBy => stats.nightsBy(rule.bedtime!),
    };
    return ItemMetric(rule.kind, value, rule.target);
  }

  /// Metrics of every mapped item in [items], by item id.
  static Map<String, ItemMetric> forItems(Iterable<RoadmapItem> items, WeekLogStats stats) => {
    for (final i in items) i.id: ?of(i, stats),
  };
}
