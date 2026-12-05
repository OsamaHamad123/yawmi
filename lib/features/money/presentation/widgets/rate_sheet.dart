import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

/// Small keypad sheet for the USD → EGP rate. Used inline from Money ("ما في
/// سعر صرف · حطّه هلأ") and from Settings, so nobody has to go hunting for
/// a text field. Returns null when dismissed.
Future<double?> showRateSheet(BuildContext context, {double? initial}) =>
    showDsSheet<double>(
      context: context,
      title: MoneyStrings.rateTitle,
      builder: (_) => RateForm(initial: initial),
    );

class RateForm extends StatefulWidget {
  const RateForm({super.key, this.initial});

  final double? initial;

  @override
  State<RateForm> createState() => _RateFormState();
}

class _RateFormState extends State<RateForm> {
  late String _value = _latin(widget.initial);

  static String _latin(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  }

  double? get _rate {
    final v = double.tryParse(_value);
    return (v == null || v <= 0) ? null : v;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsAmountDisplay(value: _value, unit: S.egp),
        Text(
          '= ١ ${S.usd}',
          textAlign: TextAlign.center,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x3),
        DsNumericKeypad(
          value: _value,
          maxIntegerDigits: 4,
          onChanged: (v) => setState(() => _value = v),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          label: MoneyStrings.save,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: _rate == null ? null : () => Navigator.of(context).pop(_rate),
        ),
      ],
    );
  }
}
