import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/utils/dates.dart';
import '../../domain/receivable.dart';
import 'money_fields.dart';

/// What the receivable sheet returns (the cubit builds / updates the row).
typedef ReceivableDraft = ({
  double amount,
  Currency currency,
  String fromWhom,
  DateTime? expectedOn,
  DateTime? lastFollowUpOn,
  String? note,
});

/// Add / edit money owed to Osama (J5). [existing] fills the form.
Future<ReceivableDraft?> showReceivableSheet(
  BuildContext context, {
  Receivable? existing,
  DateTime? today,
}) => showDsSheet<ReceivableDraft>(
  context: context,
  title: MoneyStrings.receivableSheetTitle,
  builder: (_) =>
      ReceivableForm(existing: existing, today: today ?? Dates.today()),
);

class ReceivableForm extends StatefulWidget {
  const ReceivableForm({super.key, this.existing, required this.today});

  final Receivable? existing;
  final DateTime today;

  @override
  State<ReceivableForm> createState() => _ReceivableFormState();
}

class _ReceivableFormState extends State<ReceivableForm> {
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : _plain(widget.existing!.amount),
  );
  late final _who = TextEditingController(
    text: widget.existing?.fromWhom ?? '',
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late Currency _currency = widget.existing?.currency ?? Currency.usd;
  late DateTime? _expected = widget.existing?.expectedOn;
  late DateTime? _followUp = widget.existing?.lastFollowUpOn;

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  @override
  void dispose() {
    _amount.dispose();
    _who.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? initial, {required bool future}) =>
      showDatePicker(
        context: context,
        initialDate: initial ?? widget.today,
        firstDate: DateTime(2020),
        lastDate: future ? DateTime(widget.today.year + 5) : widget.today,
      );

  void _save() {
    final amount = MoneyAmountField.parse(_amount.text);
    final who = _who.text.trim();
    if (amount == null) {
      showDsUndoSnackBar(context, message: MoneyStrings.invalidAmount);
      return;
    }
    if (who.isEmpty) {
      showDsUndoSnackBar(context, message: MoneyStrings.needWho);
      return;
    }
    Navigator.of(context).pop<ReceivableDraft>((
      amount: amount,
      currency: _currency,
      fromWhom: who,
      expectedOn: _expected,
      lastFollowUpOn: _followUp,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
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
        CurrencyPicker(
          value: _currency,
          onChanged: (c) => setState(() => _currency = c),
        ),
        gap,
        MoneyAmountField(controller: _amount, currency: _currency),
        gap,
        TextField(
          key: const ValueKey('who-field'),
          controller: _who,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: MoneyStrings.fromWhom),
        ),
        gap,
        MoneyDateRow(
          label: MoneyStrings.expectedOn,
          value: _expected,
          onPick: () async {
            final d = await _pick(_expected, future: true);
            if (d != null) setState(() => _expected = d);
          },
        ),
        MoneyDateRow(
          label: MoneyStrings.lastFollowUp,
          value: _followUp,
          onPick: () async {
            final d = await _pick(_followUp, future: false);
            if (d != null) setState(() => _followUp = d);
          },
        ),
        // Own line: next to the date it overflows a small phone at 130%.
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: DsButton(
            label: MoneyStrings.followedUpToday,
            icon: DsIcons.check,
            variant: DsButtonVariant.ghost,
            size: DsButtonSize.small,
            onPressed: () => setState(() => _followUp = widget.today),
          ),
        ),
        gap,
        TextField(
          controller: _note,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: MoneyStrings.note,
            isDense: true,
          ),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          key: const ValueKey('receivable-save'),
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
