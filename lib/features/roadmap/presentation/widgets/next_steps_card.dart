import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/area.dart';
import '../../domain/journey.dart';
import '../../domain/roadmap_item.dart';
import '../roadmap_state.dart';
import 'plan_item_row.dart';

/// One row per active area: its next open step and its next milestone.
/// A tap opens the area detail (full timeline + statuses).
class NextStepsCard extends StatelessWidget {
  const NextStepsCard({super.key, required this.state, required this.onOpenArea});

  final RoadmapState state;
  final ValueChanged<String> onOpenArea;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final active = state.areas.where(state.isActive).toList();
    return DsCard(
      title: RoadmapStrings.nextStepsTitle,
      padding: EdgeInsetsDirectional.fromSTEB(0, ds.space.x4, 0, ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, area) in active.indexed) ...[
            if (i > 0) Divider(height: 1, color: ds.colors.line),
            _AreaNextRow(
              key: ValueKey('next-${area.id}'),
              area: area,
              step: Journey.nextStep(
                items: state.items,
                areaId: area.id,
                week: state.week,
                statusOf: state.statusOf,
              ),
              milestone: Journey.nextMilestone(
                items: state.items,
                areaId: area.id,
                statusOf: state.statusOf,
              ),
              started: state.started,
              onTap: () => onOpenArea(area.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _AreaNextRow extends StatelessWidget {
  const _AreaNextRow({
    super.key,
    required this.area,
    required this.step,
    required this.milestone,
    required this.started,
    required this.onTap,
  });

  final Area area;
  final NextStep? step;
  final RoadmapItem? milestone;
  final bool started;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = step;
    final label = !started
        ? RoadmapStrings.stepFirst
        : s != null && s.isNow
        ? RoadmapStrings.stepNow
        : RoadmapStrings.stepNext;
    final stepText = s == null
        ? RoadmapStrings.allStepsDone
        : '$label: ${planDigits(s.item.title)}';
    final m = milestone;
    final when = m?.extra?.trim();
    final milestoneText = m == null
        ? null
        : [
            '${RoadmapStrings.milestone}: ${planDigits(m.title)}',
            if (when != null && when.isNotEmpty) planDigits(when),
          ].join(' · ');

    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: ds.space.frequentTouch),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.x4,
                vertical: ds.space.x3,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.only(top: ds.space.x1),
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(color: c.area(area.id), shape: BoxShape.circle),
                    ),
                  ),
                  SizedBox(width: ds.space.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(area.nameAr, style: ds.type.label.copyWith(color: c.inkMuted)),
                        SizedBox(height: ds.space.x1),
                        Text(
                          stepText,
                          style: ds.type.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (milestoneText != null) ...[
                          SizedBox(height: ds.space.x1),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DsIcon(DsIcons.flag, size: 16, color: c.inkMuted),
                              SizedBox(width: ds.space.x1),
                              Expanded(
                                child: Text(
                                  milestoneText,
                                  style: ds.type.caption.copyWith(color: c.inkMuted),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: ds.space.x2),
                  DsIcon(DsIcons.caretRight, color: c.inkMuted, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
