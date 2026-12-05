import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import 'money_format.dart';

/// Tap on an expense in Money: what it was, and the "مصروف شغل" switch
/// (J6). Returns the new `isWork`, or null when dismissed / unchanged.
Future<bool?> showExpenseSheet(BuildContext context, Expense expense) =>
    showDsSheet<bool>(
      context: context,
      title: MoneyStrings.expenseSheetTitle,
      builder: (_) => ExpenseDetailsForm(expense: expense),
    );

class ExpenseDetailsForm extends StatefulWidget {
  const ExpenseDetailsForm({super.key, required this.expense});

  final Expense expense;

  @override
  State<ExpenseDetailsForm> createState() => _ExpenseDetailsFormState();
}

class _ExpenseDetailsFormState extends State<ExpenseDetailsForm> {
  late bool _work = widget.expense.isWork;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final e = widget.expense;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsListRow(
          leadingIcon: MoneyFormat.categoryIcon(e.category),
          title: MoneyFormat.category(e.category),
          subtitle: [MoneyFormat.shortDate(e.date), ?e.note].join(' · '),
          trailingText: MoneyFormat.amount(e.amount, e.currency),
        ),
        SizedBox(height: ds.space.x2),
        DsToggleTile(
          title: MoneyStrings.workExpense,
          subtitle: MoneyStrings.workExpenseHint,
          icon: DsIcons.briefcase,
          value: _work,
          onChanged: (v) => setState(() => _work = v),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          label: MoneyStrings.save,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: () =>
              Navigator.of(context).pop(_work == e.isWork ? null : _work),
        ),
      ],
    );
  }
}
