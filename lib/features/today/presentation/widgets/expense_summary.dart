import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/money_enums.dart';
import 'today_format.dart';

/// "مصاريف اليوم · ١٢٠ ج.م  (+)": one line on Today (UX audit wave B
/// budget) that opens the expense sheet. The day's expenses (swipe =
/// delete + undo) fold out from the caret, closed by default.
class ExpenseSummary extends StatefulWidget {
  const ExpenseSummary({
    super.key,
    required this.expenses,
    required this.totals,
    required this.onAdd,
    required this.onDelete,
    this.initiallyExpanded = false,
  });

  /// Newest first.
  final List<Expense> expenses;
  final Map<Currency, double> totals;
  final VoidCallback onAdd;
  final ValueChanged<Expense> onDelete;
  final bool initiallyExpanded;

  @override
  State<ExpenseSummary> createState() => _ExpenseSummaryState();
}

class _ExpenseSummaryState extends State<ExpenseSummary> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final expenses = widget.expenses;
    final open = _expanded && expenses.isNotEmpty;
    return DsCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DsListRow(
                  key: const ValueKey('expense-summary'),
                  leadingIcon: DsIcons.wallet,
                  title: TodayStrings.expensesToday,
                  trailingText: expenses.isEmpty
                      ? TodayStrings.noExpensesShort
                      : TodayFormat.totals(widget.totals),
                  trailing: ExcludeSemantics(
                    child: DsIcon(DsIconsBold.plus, size: 20, color: ds.colors.primary),
                  ),
                  onTap: widget.onAdd,
                ),
              ),
              if (expenses.isNotEmpty)
                DsIconButton(
                  key: const ValueKey('expense-expand'),
                  icon: open ? DsIcons.caretUp : DsIcons.caretDown,
                  semanticLabel: open ? TodayStrings.hideExpenses : TodayStrings.showExpenses,
                  onPressed: () => setState(() => _expanded = !_expanded),
                  haptic: DsHaptic.selection,
                ),
            ],
          ),
          if (open)
            for (final e in expenses)
              DsListRow(
                key: ValueKey('expense-row-${e.id}'),
                deleteKey: ValueKey('expense-${e.id}'),
                leadingIcon: TodayFormat.categoryIcon(e.category),
                title: TodayFormat.category(e.category),
                subtitle: e.note,
                trailingText: TodayFormat.money(e.amount, e.currency),
                onDelete: () => widget.onDelete(e),
                deleteLabel: TodayStrings.deleteExpense,
              ),
        ],
      ),
    );
  }
}
