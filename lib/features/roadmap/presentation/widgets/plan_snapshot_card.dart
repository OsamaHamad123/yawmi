import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../roadmap_state.dart';

/// Compact plan summary for the top of the Progress tab: "where am I" in
/// one card — the week, each active area's progress this week, and one
/// line for the areas that start later. The whole card opens the Roadmap.
class PlanSnapshotCard extends StatelessWidget {
  const PlanSnapshotCard({super.key, required this.state, required this.onOpen});

  final RoadmapState state;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final active = state.activeSummaries;
    final later = state.laterSummaries.length;
    return DsCard(
      title: '${RoadmapStrings.title} · ${S.week(state.week)}',
      actionLabel: RoadmapStrings.fullPlan,
      onAction: onOpen,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (active.isEmpty)
            Text(RoadmapStrings.emptyPlan, style: ds.type.body.copyWith(color: c.inkMuted))
          else
            Wrap(
              spacing: ds.space.x2,
              runSpacing: ds.space.x2,
              children: [for (final s in active) _AreaPill(summary: s)],
            ),
          if (later > 0) ...[
            SizedBox(height: ds.space.x3),
            Text(WeekStrings.laterAreas(later), style: ds.type.caption.copyWith(color: c.inkMuted)),
          ],
        ],
      ),
    );
  }
}

class _AreaPill extends StatelessWidget {
  const _AreaPill({required this.summary});

  final AreaSummary summary;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = summary;
    final color = c.area(s.area.id);
    final progress = s.weekTotal == 0
        ? null
        : s.weekDone == 0
        ? RoadmapStrings.thisWeekItems(s.weekTotal)
        : RoadmapStrings.thisWeekDone(s.weekDone, s.weekTotal);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x3, vertical: ds.space.x2),
      decoration: BoxDecoration(color: c.areaSoft(s.area.id), borderRadius: ds.radii.chipBorder),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: ds.space.x2),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: s.area.nameAr,
                style: ds.type.label,
                children: [
                  if (progress != null)
                    TextSpan(
                      text: ' · $progress',
                      style: ds.type.caption.copyWith(color: c.inkMuted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
