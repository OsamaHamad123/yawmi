import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/money_calculator.dart';
import 'money_format.dart';

/// Horizontal bars by category. Plain widgets instead of fl_chart: a
/// FractionallySizedBox grows from the start edge, so it is RTL-correct for
/// free and the Arabic labels stay real text (readable, accessible).
class CategoryBars extends StatelessWidget {
  const CategoryBars({super.key, required this.items});

  final List<CategoryTotal> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: MoneyStrings.byCategory,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                MoneyStrings.noExpenses,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          : Column(
              children: [
                for (final item in items) _Bar(item: item),
              ],
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.item});

  final CategoryTotal item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(MoneyFormat.categoryIcon(item.category),
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(MoneyFormat.category(item.category),
                    style: theme.textTheme.bodyMedium),
              ),
              Text(
                MoneyFormat.both(item.amounts),
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 10,
              color: theme.colorScheme.surfaceContainerHighest,
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: item.weight.clamp(0.02, 1.0),
                heightFactor: 1,
                child: ColoredBox(color: theme.colorScheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
