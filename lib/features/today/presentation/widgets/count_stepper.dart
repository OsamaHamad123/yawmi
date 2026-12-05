import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';

/// "label  [−] value [+]" row used for Quran pages, focus and English.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onIncrement,
    required this.onDecrement,
    this.icon,
  });

  final String label;
  final int value;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        IconButton.filledTonal(
          tooltip: TodayStrings.decrease,
          onPressed: value > 0 ? onDecrement : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 44,
          child: Text(
            arNum(value),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filled(
          tooltip: TodayStrings.increase,
          onPressed: onIncrement,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
