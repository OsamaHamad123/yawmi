import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/week_plan.dart';
import 'progress_ring.dart';

/// "الأسبوع N · المرحلة N" + the X/Y ring (+ a note before the start).
class WeekHeader extends StatelessWidget {
  const WeekHeader({super.key, required this.position, required this.done, required this.total});

  final WeekPosition position;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final month = position.month;
    return SectionCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WeekStrings.header(position.week, position.phase),
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (month != null) ...[
                  const SizedBox(height: 4),
                  Text(WeekStrings.monthNote(month), style: theme.textTheme.bodyMedium),
                ],
                if (!position.hasStarted) ...[
                  const SizedBox(height: 6),
                  Text(
                    WeekStrings.startsOn(position.programStart),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          ProgressRing(done: done, total: total),
        ],
      ),
    );
  }
}
