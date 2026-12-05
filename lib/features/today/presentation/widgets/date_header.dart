import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import 'today_format.dart';

/// Date card with previous/next arrows. In RTL the Row starts on the right,
/// so "previous" (first child) sits on the right, like turning a page.
class DateHeader extends StatelessWidget {
  const DateHeader({
    super.key,
    required this.date,
    required this.isToday,
    required this.canGoNext,
    required this.programStarted,
    required this.week,
    required this.phase,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime date;
  final bool isToday;
  final bool canGoNext;
  final bool programStarted;
  final int week;
  final int phase;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Row(
          children: [
            // chevron_left/right have matchTextDirection, so they mirror in RTL.
            IconButton(
              tooltip: TodayStrings.previousDay,
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          TodayFormat.longDate(date),
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isToday) ...[
                        const SizedBox(width: 8),
                        _TodayBadge(theme: theme),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    programStarted
                        ? TodayStrings.weekPhase(week, phase)
                        : S.beforeStart,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: TodayStrings.nextDay,
              onPressed: canGoNext ? onNext : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayBadge extends StatelessWidget {
  const _TodayBadge({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Text(
            TodayStrings.todayBadge,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onPrimaryContainer),
          ),
        ),
      );
}
