import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/money_enums.dart';
import 'today_format.dart';

/// The day's expenses (newest first) + the total per currency.
class ExpenseList extends StatelessWidget {
  const ExpenseList({
    super.key,
    required this.expenses,
    required this.totals,
    required this.onDelete,
  });

  final List<Expense> expenses;
  final Map<Currency, double> totals;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    if (expenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(TodayStrings.noExpenses, textAlign: TextAlign.center, style: muted),
      );
    }
    final totalText = [
      for (final c in Currency.values)
        if (totals[c] != null) TodayFormat.money(totals[c]!, c),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in expenses)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(TodayFormat.category(e.category)),
            subtitle: e.note == null ? null : Text(e.note!, style: muted),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  TodayFormat.money(e.amount, e.currency),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                IconButton(
                  tooltip: TodayStrings.deleteExpense,
                  onPressed: () => onDelete(e),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(child: Text(TodayStrings.dayTotal, style: muted)),
            Text(
              totalText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
