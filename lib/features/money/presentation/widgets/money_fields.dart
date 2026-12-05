import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import 'limits_sheet.dart';

/// Small shared inputs of the receivable / subscription sheets.

/// Amount text field (Latin or Arabic-Indic digits, one decimal point).
class MoneyAmountField extends StatelessWidget {
  const MoneyAmountField({
    super.key,
    required this.controller,
    required this.currency,
  });

  final TextEditingController controller;
  final Currency currency;

  static double? parse(String text) => parseLimit(text.replaceAll('٫', '.'));

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('amount-field'),
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textAlign: TextAlign.center,
    style: context.ds.type.numeric(context.ds.type.headline),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩.٫]'))],
    decoration: InputDecoration(
      hintText: MoneyStrings.amount,
      suffixText: currency == Currency.usd ? S.usd : S.egp,
    ),
  );
}

/// EGP / USD chips.
class CurrencyPicker extends StatelessWidget {
  const CurrencyPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Currency value;
  final ValueChanged<Currency> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: ds.space.x2,
      children: [
        for (final c in Currency.values)
          DsChip(
            label: c == Currency.usd ? S.usd : S.egp,
            selected: value == c,
            onSelected: (_) => onChanged(c),
          ),
      ],
    );
  }
}

/// A labelled row with a date button ("بلا تاريخ" when null).
class MoneyDateRow extends StatelessWidget {
  const MoneyDateRow({
    super.key,
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final text = value == null
        ? MoneyStrings.noDate
        : arNum('${value!.day}/${value!.month}/${value!.year}');
    return Row(
      children: [
        Expanded(child: Text(label, style: ds.type.body)),
        DsButton(
          label: text,
          icon: DsIcons.calendarBlank,
          variant: DsButtonVariant.ghost,
          size: DsButtonSize.small,
          semanticLabel: '$label: $text',
          onPressed: onPick,
        ),
      ],
    );
  }
}
