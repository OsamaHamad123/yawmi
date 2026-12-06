import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../roadmap/domain/item_status.dart';
import '../../../roadmap/domain/roadmap_item.dart';
import '../../../roadmap/presentation/widgets/plan_item_row.dart';
import '../../domain/item_metrics.dart';
import 'area_items_group.dart';

/// H1 "تركيز الأسبوع": the 2–3 items picked in last Friday's planning
/// (H6), on top of Week. Same rows as the area groups (status dot, expand
/// for "how"), each with its area dot, so the focus reads first.
class WeekFocusCard extends StatelessWidget {
  const WeekFocusCard({
    super.key,
    required this.items,
    required this.statusOf,
    required this.metrics,
    required this.onCycleStatus,
    this.onJumpStatus,
  });

  final List<RoadmapItem> items;
  final ItemStatus Function(String itemId) statusOf;
  final Map<String, ItemMetric> metrics;
  final void Function(String itemId)? onCycleStatus;
  final void Function(String itemId)? onJumpStatus;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final done = items.where((i) => statusOf(i.id) == ItemStatus.done).length;
    return DsCard(
      title: WeekPlanStrings.focusTitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            WeekPlanStrings.focusDone(done, items.length),
            style: ds.type.numeric(ds.type.label).copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(width: ds.space.x2),
          DsIcon(DsIcons.target, size: 20, color: ds.colors.primary),
        ],
      ),
      padding: EdgeInsetsDirectional.fromSTEB(ds.space.x4, ds.space.x4, ds.space.x2, ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) Divider(height: 1, color: ds.colors.line),
            PlanItemRow(
              key: ValueKey('focus-${item.id}'),
              item: item,
              status: statusOf(item.id),
              onCycleStatus: onCycleStatus == null ? null : () => onCycleStatus!(item.id),
              onJumpStatus: onJumpStatus == null ? null : () => onJumpStatus!(item.id),
              footer: switch (metrics[item.id]) {
                final m? => ItemMetricLine(metric: m, areaId: item.areaId),
                null => null,
              },
            ),
          ],
        ],
      ),
    );
  }
}
