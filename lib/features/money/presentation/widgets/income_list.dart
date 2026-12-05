import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/income.dart';
import '../../../../core/widgets/state_views.dart';
import 'money_format.dart';

class IncomeList extends StatelessWidget {
  const IncomeList({super.key, required this.items, required this.onAdd, required this.onDelete});

  final List<Income> items;
  final VoidCallback onAdd;
  final ValueChanged<Income> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: MoneyStrings.income,
      trailing: TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded),
        label: const Text(MoneyStrings.addIncome),
      ),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                MoneyStrings.noIncome,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          : Column(
              children: [
                for (final i in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(Icons.payments_rounded,
                          color: theme.colorScheme.onPrimaryContainer),
                    ),
                    title: Text(MoneyFormat.amount(i.amount, i.currency),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text([
                      MoneyFormat.source(i.source),
                      MoneyFormat.shortDate(i.date),
                      if (i.note != null) i.note!,
                    ].join(' · ')),
                    trailing: IconButton(
                      tooltip: S.delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => onDelete(i),
                    ),
                  ),
              ],
            ),
    );
  }
}
