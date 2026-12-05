import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/theme/app_colors.dart';
import '../roadmap_state.dart';

/// One area in the roadmap list: color, name, progress %, phase badge.
/// Inactive areas are greyed out with "بتبدأ بالمرحلة N".
class AreaSummaryTile extends StatelessWidget {
  const AreaSummaryTile({super.key, required this.summary, required this.onTap});

  final AreaSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final area = summary.area;
    final color = AppColors.fromHex(area.color);
    return Opacity(
      opacity: summary.active ? 1 : 0.55,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 5),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 8, backgroundColor: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        area.nameAr,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _PhaseBadge(phase: area.phaseStart, color: color),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: summary.ratio,
                    minHeight: 8,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        summary.active
                            ? RoadmapStrings.doneOf(summary.done, summary.total)
                            : S.startsInPhase(area.phaseStart),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      RoadmapStrings.percent(summary.ratio),
                      style: theme.textTheme.labelLarge?.copyWith(color: color),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.phase, required this.color});

  final int phase;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      S.phase(phase),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
    ),
  );
}
