import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/income.dart';
import 'money_format.dart';

/// Collapsed lists show this many rows, then "كلها".
const _collapsed = 5;

/// This month's expenses, newest first. Swipe (or TalkBack action) deletes;
/// the page shows the undo toast. Tap opens the details (work toggle).
class ExpenseList extends StatefulWidget {
  const ExpenseList({super.key, required this.items, required this.onDelete, this.onTap});

  final List<Expense> items;
  final ValueChanged<Expense> onDelete;
  final ValueChanged<Expense>? onTap;

  @override
  State<ExpenseList> createState() => _ExpenseListState();
}

class _ExpenseListState extends State<ExpenseList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final shown = _all ? items : items.take(_collapsed).toList();
    return _ListCard(
      title: MoneyStrings.recentExpenses,
      empty: MoneyStrings.noExpenses,
      total: items.length,
      expanded: _all,
      onToggle: () => setState(() => _all = !_all),
      rows: [
        for (final e in shown)
          DsListRow(
            key: ValueKey('expense-${e.id}'),
            deleteKey: ValueKey('del-expense-${e.id}'),
            leadingIcon: MoneyFormat.categoryIcon(e.category),
            title: MoneyFormat.category(e.category),
            subtitle: [
              MoneyFormat.shortDate(e.date),
              if (e.isWork) MoneyStrings.workTag,
              ?e.note,
            ].join(' · '),
            trailingText: '− ${MoneyFormat.amount(e.amount, e.currency)}',
            onTap: widget.onTap == null ? null : () => widget.onTap!(e),
            onDelete: () => widget.onDelete(e),
          ),
      ],
    );
  }
}

/// This month's income, newest first, in `success` (UX §4.8 colors).
class IncomeList extends StatefulWidget {
  const IncomeList({
    super.key,
    required this.items,
    required this.onAdd,
    required this.onDelete,
    this.onTap,
  });

  final List<Income> items;
  final VoidCallback onAdd;
  final ValueChanged<Income> onDelete;

  /// Tap: split (or re-split) this income (J4).
  final ValueChanged<Income>? onTap;

  @override
  State<IncomeList> createState() => _IncomeListState();
}

class _IncomeListState extends State<IncomeList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final success = context.ds.colors.success;
    final items = widget.items;
    final shown = _all ? items : items.take(_collapsed).toList();
    return _ListCard(
      title: MoneyStrings.income,
      empty: MoneyStrings.noIncome,
      total: items.length,
      expanded: _all,
      onToggle: () => setState(() => _all = !_all),
      action: DsButton(
        label: MoneyStrings.addIncome,
        icon: DsIcons.plus,
        variant: DsButtonVariant.ghost,
        size: DsButtonSize.small,
        onPressed: widget.onAdd,
      ),
      rows: [
        for (final i in shown)
          DsListRow(
            key: ValueKey('income-${i.id}'),
            deleteKey: ValueKey('del-income-${i.id}'),
            leadingIcon: MoneyFormat.sourceIcon(i.source),
            leadingColor: success,
            title: MoneyFormat.source(i.source),
            subtitle: [
              MoneyFormat.shortDate(i.date),
              if (i.allocation != null) MoneyStrings.envelopesTitle,
              ?i.note,
            ].join(' · '),
            trailingText: '+ ${MoneyFormat.amount(i.amount, i.currency)}',
            onTap: widget.onTap == null ? null : () => widget.onTap!(i),
            onDelete: () => widget.onDelete(i),
          ),
      ],
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.title,
    required this.empty,
    required this.total,
    required this.expanded,
    required this.onToggle,
    required this.rows,
    this.action,
  });

  final String title;
  final String empty;
  final int total;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> rows;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4),
            child: DsSectionTitle(title, trailing: action),
          ),
          if (rows.isEmpty)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.x4,
                ds.space.x2,
                ds.space.x4,
                ds.space.x2,
              ),
              child: Text(empty, style: ds.type.body.copyWith(color: ds.colors.inkMuted)),
            )
          else
            ...rows,
          if (total > _collapsed)
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x2),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DsButton(
                  label: expanded
                      ? MoneyStrings.showLess
                      : '${MoneyStrings.showAll} (${MoneyStrings.entries(total)})',
                  variant: DsButtonVariant.ghost,
                  size: DsButtonSize.small,
                  onPressed: onToggle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
