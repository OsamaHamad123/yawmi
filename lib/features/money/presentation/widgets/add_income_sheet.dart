import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/utils/dates.dart';
import 'money_format.dart';

/// What the sheet returns when the user picks a source.
typedef IncomeDraft = ({
  double amount,
  Currency currency,
  IncomeSource source,
  DateTime date,
  String? note,
});

/// Income sheet (UX §4.8.1): in-sheet keypad, currency, then tapping a
/// source saves (same "pick = save" pattern as the expense sheet).
/// Returns null when dismissed.
Future<IncomeDraft?> showAddIncomeSheet(BuildContext context, {DateTime? today}) =>
    showDsSheet<IncomeDraft>(
      context: context,
      title: MoneyStrings.incomeSheetTitle,
      builder: (_) => AddIncomeForm(today: today ?? Dates.today()),
    );

/// The sheet body; public so widget tests can pump it without a route.
class AddIncomeForm extends StatefulWidget {
  const AddIncomeForm({super.key, required this.today});

  final DateTime today;

  @override
  State<AddIncomeForm> createState() => _AddIncomeFormState();
}

class _AddIncomeFormState extends State<AddIncomeForm> {
  final _note = TextEditingController();
  String _amount = '';
  // Most income is freelance work paid in dollars.
  Currency _currency = Currency.usd;
  late DateTime _date = widget.today;

  double? get _value {
    final v = double.tryParse(_amount);
    return (v == null || v <= 0) ? null : v;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: widget.today,
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save(IncomeSource source) {
    final amount = _value;
    if (amount == null) return;
    DsHaptics.log();
    Navigator.of(context).pop<IncomeDraft>((
      amount: amount,
      currency: _currency,
      source: source,
      date: _date,
      note: _note.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isToday = Dates.key(_date) == Dates.key(widget.today);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final c in Currency.values) ...[
              DsChip(
                label: c == Currency.usd ? S.usd : S.egp,
                selected: _currency == c,
                onSelected: (_) => setState(() => _currency = c),
              ),
              SizedBox(width: ds.space.x2),
            ],
          ],
        ),
        SizedBox(height: ds.space.x2),
        DsAmountDisplay(
          value: _amount,
          unit: _currency == Currency.usd ? S.usd : S.egp,
        ),
        SizedBox(height: ds.space.x3),
        Text(
          _value == null ? MoneyStrings.needAmount : MoneyStrings.pickSource,
          textAlign: TextAlign.center,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x2),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (final s in IncomeSource.values)
              DsChip(
                label: MoneyFormat.source(s),
                icon: MoneyFormat.sourceIcon(s),
                large: true,
                enabled: _value != null,
                haptic: DsHaptic.none,
                onSelected: (_) => _save(s),
                onDisabledTap: () => showDsUndoSnackBar(
                  context,
                  message: MoneyStrings.needAmount,
                ),
              ),
          ],
        ),
        SizedBox(height: ds.space.x3),
        DsNumericKeypad(
          value: _amount,
          onChanged: (v) => setState(() => _amount = v),
        ),
        SizedBox(height: ds.space.x2),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _note,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: MoneyStrings.note,
                  isDense: true,
                ),
              ),
            ),
            SizedBox(width: ds.space.x2),
            DsButton(
              label: isToday ? MoneyStrings.today : MoneyFormat.shortDate(_date),
              icon: DsIcons.calendarBlank,
              variant: DsButtonVariant.ghost,
              size: DsButtonSize.small,
              semanticLabel: '${MoneyStrings.date}: ${isToday ? MoneyStrings.today : MoneyFormat.shortDate(_date)}',
              onPressed: _pickDate,
            ),
          ],
        ),
      ],
    );
  }
}
