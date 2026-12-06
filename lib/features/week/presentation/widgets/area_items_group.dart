import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../roadmap/domain/item_status.dart';
import '../../../roadmap/presentation/widgets/plan_item_row.dart';
import '../../domain/item_metrics.dart';
import '../week_state.dart';

/// An active area's card (area stripe + "x من y") with its items as rows.
class AreaItemsGroup extends StatelessWidget {
  const AreaItemsGroup({
    super.key,
    required this.group,
    required this.done,
    required this.statusOf,
    required this.metrics,
    required this.onCycleStatus,
    this.onJumpStatus,
    this.onMakeMainTask,
  });

  final AreaItems group;
  final int done;
  final ItemStatus Function(String itemId) statusOf;
  final Map<String, ItemMetric> metrics;
  final void Function(String itemId)? onCycleStatus;
  final void Function(String itemId)? onJumpStatus;

  /// Long-press an item: make its title the main task of a day.
  final void Function(String title)? onMakeMainTask;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final area = group.area;
    return DsCard(
      areaId: area.id,
      title: area.nameAr,
      trailing: Text(
        WeekStrings.doneOf(done, group.items.length),
        style: ds.type.numeric(ds.type.label).copyWith(color: ds.colors.inkMuted),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(ds.space.x4, ds.space.x4, ds.space.x2, ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in group.items.indexed) ...[
            if (i > 0) Divider(height: 1, color: ds.colors.line),
            PlanItemRow(
              key: ValueKey(item.id),
              item: item,
              status: statusOf(item.id),
              onCycleStatus: onCycleStatus == null ? null : () => onCycleStatus!(item.id),
              onJumpStatus: onJumpStatus == null ? null : () => onJumpStatus!(item.id),
              onMakeMainTask: onMakeMainTask == null ? null : () => onMakeMainTask!(item.title),
              footer: switch (metrics[item.id]) {
                final m? => ItemMetricLine(metric: m, areaId: area.id),
                null => null,
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// "٢٨ من ٣٥ صلاة" + a thin bar in the area color, from the daily logs.
class ItemMetricLine extends StatelessWidget {
  const ItemMetricLine({super.key, required this.metric, required this.areaId});

  final ItemMetric metric;
  final String areaId;

  static String text(ItemMetric m) => switch (m.kind) {
    ItemMetricKind.prayers => WeekStrings.metricPrayers(m.value, m.target),
    ItemMetricKind.quranPages => WeekStrings.metricPages(m.value, m.target),
    ItemMetricKind.gym => WeekStrings.metricGym(m.value, m.target),
    ItemMetricKind.sleepBy => WeekStrings.metricSleep(m.value, m.target),
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final label = text(metric);
    return Semantics(
      label: '${WeekStrings.thisWeekProgress}: $label، ${WeekStrings.metricFromLogs}',
      excludeSemantics: true,
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              style: ds.type.numeric(ds.type.caption).copyWith(color: ds.colors.inkMuted),
            ),
          ),
          SizedBox(width: ds.space.x2),
          SizedBox(
            width: 56,
            child: DsProgressBar(value: metric.ratio, height: 4, color: ds.colors.area(areaId)),
          ),
        ],
      ),
    );
  }
}
