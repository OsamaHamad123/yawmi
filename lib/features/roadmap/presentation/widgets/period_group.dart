import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';

/// A timeline step: a dot + label ("الأسبوع 3") and its item cards.
/// The current period gets a filled dot and a "هلأ" tag.
class PeriodGroup extends StatelessWidget {
  const PeriodGroup({super.key, required this.label, required this.children, this.current = false});

  final String label;
  final bool current;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                current ? Icons.circle : Icons.circle_outlined,
                size: 12,
                color: current ? scheme.primary : scheme.outline,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: current ? scheme.primary : null,
                ),
              ),
              if (current) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    RoadmapStrings.currentPeriod,
                    style: theme.textTheme.labelSmall?.copyWith(color: scheme.onPrimaryContainer),
                  ),
                ),
              ],
            ],
          ),
          // A thin line on the start side makes the groups read as a timeline.
          Container(
            margin: const EdgeInsetsDirectional.only(start: 5),
            padding: const EdgeInsetsDirectional.only(start: 12),
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: scheme.outlineVariant, width: 2)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}
