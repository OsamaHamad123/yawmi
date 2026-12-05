import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/recurring_expense.dart';
import 'money_fields.dart';
import 'money_format.dart';

typedef RecurringDraft = ({
  String name,
  double amount,
  Currency currency,
  ExpenseCategory category,
  int dayOfMonth,
  bool isWork,
});

/// Add / edit a fixed monthly expense (J7).
Future<RecurringDraft?> showRecurringSheet(
  BuildContext context, {
  RecurringExpense? existing,
}) => showDsSheet<RecurringDraft>(
  context: context,
  title: MoneyStrings.subSheetTitle,
  builder: (_) => RecurringForm(existing: existing),
);

class RecurringForm extends StatefulWidget {
  const RecurringForm({super.key, this.existing});

  final RecurringExpense? existing;

  @override
  State<RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<RecurringForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : _plain(widget.existing!.amount),
  );
  late Currency _currency = widget.existing?.currency ?? Currency.egp;
  late ExpenseCategory _category =
      widget.existing?.category ?? ExpenseCategory.subs;
  late int _day = widget.existing?.dayOfMonth ?? 1;
  late bool _work = widget.existing?.isWork ?? false;

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final amount = MoneyAmountField.parse(_amount.text);
    final name = _name.text.trim();
    if (name.isEmpty) {
      showDsUndoSnackBar(context, message: MoneyStrings.needName);
      return;
    }
    if (amount == null) {
      showDsUndoSnackBar(context, message: MoneyStrings.invalidAmount);
      return;
    }
    Navigator.of(context).pop<RecurringDraft>((
      name: name,
      amount: amount,
      currency: _currency,
      category: _category,
      dayOfMonth: _day,
      isWork: _work,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final gap = SizedBox(height: ds.space.x2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('name-field'),
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: MoneyStrings.name),
        ),
        gap,
        CurrencyPicker(
          value: _currency,
          onChanged: (c) => setState(() => _currency = c),
        ),
        gap,
        MoneyAmountField(controller: _amount, currency: _currency),
        gap,
        Text(MoneyStrings.category, style: ds.type.label),
        SizedBox(height: ds.space.x1),
        Wrap(
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (final c in ExpenseCategory.values)
              DsChip(
                label: MoneyFormat.category(c),
                icon: MoneyFormat.categoryIcon(c),
                selected: _category == c,
                onSelected: (_) => setState(() => _category = c),
              ),
          ],
        ),
        gap,
        Row(
          children: [
            Expanded(child: Text(MoneyStrings.dayOfMonth, style: ds.type.body)),
            // DsStepper expands; give it a fixed width inside the row.
            SizedBox(
              width: 176,
              child: DsStepper(
                key: const ValueKey('day-stepper'),
                compact: true,
                label: MoneyStrings.dayOfMonth,
                value: _day,
                min: 1,
                max: 31,
                onChanged: (v) => setState(() => _day = v),
              ),
            ),
          ],
        ),
        DsToggleTile(
          title: MoneyStrings.workExpense,
          subtitle: MoneyStrings.workExpenseHint,
          icon: DsIcons.briefcase,
          value: _work,
          onChanged: (v) => setState(() => _work = v),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          key: const ValueKey('recurring-save'),
          label: MoneyStrings.save,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: _save,
        ),
      ],
    );
  }
}
