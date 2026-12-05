import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import 'money_format.dart';

/// Edits the monthly limit of every category (UX §4.8.2). Returns the new
/// limits (EGP; missing = no limit) or null when dismissed. [suggested]
/// fills the fields from last month's spend − 10%.
Future<Map<ExpenseCategory, double>?> showLimitsSheet(
  BuildContext context, {
  required Map<ExpenseCategory, double> current,
  Map<ExpenseCategory, double> suggested = const {},
}) =>
    showDsSheet<Map<ExpenseCategory, double>>(
      context: context,
      title: MoneyStrings.limitsTitle,
      builder: (_) => LimitsForm(current: current, suggested: suggested),
    );

/// Accepts Latin and Arabic-Indic digits; returns null for empty / zero.
double? parseLimit(String text) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  final latin = StringBuffer();
  for (final ch in text.trim().split('')) {
    final i = eastern.indexOf(ch);
    latin.write(i >= 0 ? '$i' : ch);
  }
  final v = double.tryParse(latin.toString());
  return (v == null || v <= 0) ? null : v;
}

class LimitsForm extends StatefulWidget {
  const LimitsForm({super.key, required this.current, this.suggested = const {}});

  final Map<ExpenseCategory, double> current;
  final Map<ExpenseCategory, double> suggested;

  @override
  State<LimitsForm> createState() => _LimitsFormState();
}

class _LimitsFormState extends State<LimitsForm> {
  late final _fields = {
    for (final c in ExpenseCategory.values)
      c: TextEditingController(text: _text(widget.current[c])),
  };

  static String _text(double? v) => v == null ? '' : v.toStringAsFixed(0);

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _suggest() {
    if (widget.suggested.isEmpty) {
      showDsUndoSnackBar(context, message: MoneyStrings.limitsNoSuggestion);
      return;
    }
    setState(() {
      for (final e in widget.suggested.entries) {
        _fields[e.key]!.text = _text(e.value);
      }
    });
  }

  void _save() {
    Navigator.of(context).pop<Map<ExpenseCategory, double>>({
      for (final e in _fields.entries)
        e.key: ?parseLimit(e.value.text),
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          MoneyStrings.limitsHint,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x2),
        for (final c in ExpenseCategory.values)
          Padding(
            padding: EdgeInsets.only(bottom: ds.space.x2),
            child: Row(
              children: [
                DsIcon(MoneyFormat.categoryIcon(c), size: 22, color: ds.colors.primary),
                SizedBox(width: ds.space.x3),
                Expanded(child: Text(MoneyFormat.category(c), style: ds.type.bodyL)),
                SizedBox(width: ds.space.x2),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _fields[c],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]')),
                    ],
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: MoneyStrings.noLimit,
                      suffixText: S.egp,
                    ),
                  ),
                ),
              ],
            ),
          ),
        SizedBox(height: ds.space.x2),
        DsButton(
          label: MoneyStrings.limitsSuggest,
          icon: DsIcons.sparkle,
          variant: DsButtonVariant.secondary,
          expand: true,
          onPressed: _suggest,
        ),
        SizedBox(height: ds.space.x2),
        DsButton(
          label: MoneyStrings.save,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: _save,
        ),
        SizedBox(height: ds.space.x2),
        Text(
          MoneyStrings.localOnlyNote,
          textAlign: TextAlign.center,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
      ],
    );
  }
}
