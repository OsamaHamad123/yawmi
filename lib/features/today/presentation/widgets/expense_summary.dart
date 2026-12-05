import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/money_enums.dart';
import 'today_format.dart';

/// "مصاريف اليوم · ١٢٠ ج.م  (+)": one row above the fold that opens the
/// expense sheet, then the day's expenses (swipe = delete + undo).
class ExpenseSummary extends StatelessWidget {
  const ExpenseSummary({
    super.key,
    required this.expenses,
    required this.totals,
    required this.onAdd,
    required this.onDelete,
  });

  /// Newest first.
  final List<Expense> expenses;
  final Map<Currency, double> totals;
  final VoidCallback onAdd;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsListRow(
            key: const ValueKey('expense-summary'),
            leadingIcon: DsIcons.wallet,
            title: TodayStrings.expensesToday,
            subtitle: expenses.isEmpty
                ? TodayStrings.noExpenses
                : TodayStrings.expensesCount(expenses.length),
            trailingText: TodayFormat.totals(totals),
            trailing: ExcludeSemantics(
              child: DsIcon(DsIconsBold.plus, size: 20, color: ds.colors.primary),
            ),
            onTap: onAdd,
          ),
          for (final e in expenses)
            DsListRow(
              key: ValueKey('expense-row-${e.id}'),
              deleteKey: ValueKey('expense-${e.id}'),
              leadingIcon: TodayFormat.categoryIcon(e.category),
              title: TodayFormat.category(e.category),
              subtitle: e.note,
              trailingText: TodayFormat.money(e.amount, e.currency),
              onDelete: () => onDelete(e),
              deleteLabel: TodayStrings.deleteExpense,
            ),
        ],
      ),
    );
  }
}
