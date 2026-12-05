import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/utils/dates.dart';
import 'money_format.dart';

/// What the sheet returns when the user taps save.
typedef IncomeDraft = ({
  double amount,
  Currency currency,
  IncomeSource source,
  DateTime date,
  String? note,
});

/// Bottom sheet to add income. Returns null when dismissed.
Future<IncomeDraft?> showAddIncomeSheet(BuildContext context) =>
    showModalBottomSheet<IncomeDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddIncomeSheet(),
    );

class _AddIncomeSheet extends StatefulWidget {
  const _AddIncomeSheet();

  @override
  State<_AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends State<_AddIncomeSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  // Most of Osama's income is freelance work paid in dollars.
  Currency _currency = Currency.usd;
  IncomeSource _source = IncomeSource.ownClient;
  DateTime _date = Dates.today();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: Dates.today(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      setState(() => _error = MoneyStrings.invalidAmount);
      return;
    }
    Navigator.of(context).pop<IncomeDraft>((
      amount: amount,
      currency: _currency,
      source: _source,
      date: _date,
      note: _note.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(MoneyStrings.addIncome, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amount,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: theme.textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: MoneyStrings.amount,
                      errorText: _error,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<Currency>(
                  segments: const [
                    ButtonSegment(value: Currency.usd, label: Text(S.usd)),
                    ButtonSegment(value: Currency.egp, label: Text(S.egp)),
                  ],
                  selected: {_currency},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _currency = s.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in IncomeSource.values)
                  ChoiceChip(
                    label: Text(MoneyFormat.source(s)),
                    selected: _source == s,
                    onSelected: (_) => setState(() => _source = s),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: MoneyStrings.note),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_rounded),
              title: const Text(MoneyStrings.date),
              trailing: Text(Dates.key(_date)),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text(S.save),
            ),
          ],
        ),
      ),
    );
  }
}
