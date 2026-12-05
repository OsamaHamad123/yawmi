import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../../l10n/digits.dart';
import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';

/// In-sheet 3×4 number pad with Arabic-Indic keys (UX §4.3.1), so logging
/// an expense never opens the system keyboard.
///
/// The value is a **Latin** string (`"120.5"`): storage and parsing stay
/// Latin (see `digits.dart`); only the display is Arabic. Feed it back as
/// [value] (controlled widget) and render it with [DsAmountDisplay].
/// Layout follows the reading direction: in RTL "١" is top-right and the
/// decimal "٫" bottom-right, backspace bottom-left. Long-press ⌫ clears.
class DsNumericKeypad extends StatelessWidget {
  const DsNumericKeypad({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowDecimal = true,
    this.maxDecimals = 2,
    this.maxIntegerDigits = 7,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool allowDecimal;
  final int maxDecimals;
  final int maxIntegerDigits;

  static const backspaceKey = 'back';

  /// Pure key handling (unit-tested). [key] is `'0'..'9'`, `'.'` or
  /// [backspaceKey]. Returns [value] unchanged when the key is rejected.
  static String apply(
    String value,
    String key, {
    bool allowDecimal = true,
    int maxDecimals = 2,
    int maxIntegerDigits = 7,
  }) {
    if (key == backspaceKey) {
      return value.isEmpty ? value : value.substring(0, value.length - 1);
    }
    final dot = value.indexOf('.');
    if (key == '.') {
      if (!allowDecimal || maxDecimals <= 0 || dot >= 0) return value;
      return value.isEmpty ? '0.' : '$value.';
    }
    if (dot >= 0) {
      if (value.length - dot - 1 >= maxDecimals) return value;
      return value + key;
    }
    if (value == '0') return key; // no leading zeros
    if (value.length >= maxIntegerDigits) return value;
    return value + key;
  }

  void _press(String key) {
    final next = apply(
      value,
      key,
      allowDecimal: allowDecimal,
      maxDecimals: maxDecimals,
      maxIntegerDigits: maxIntegerDigits,
    );
    if (next == value) return;
    DsHaptics.selection();
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    Widget digit(String d) =>
        _Key(label: arNum(d), semanticLabel: arNum(d), onTap: () => _press(d));
    final rows = [
      [digit('1'), digit('2'), digit('3')],
      [digit('4'), digit('5'), digit('6')],
      [digit('7'), digit('8'), digit('9')],
      [
        if (allowDecimal)
          _Key(
            label: '٫',
            semanticLabel: DsStrings.decimalPoint,
            onTap: () => _press('.'),
          )
        else
          const SizedBox.shrink(),
        digit('0'),
        _Key(
          icon: DsIcons.backspace,
          semanticLabel: DsStrings.backspace,
          semanticHint: DsStrings.backspaceHint,
          onTap: () => _press(backspaceKey),
          onLongPress: value.isEmpty
              ? null
              : () {
                  DsHaptics.log();
                  onChanged('');
                },
        ),
      ],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Padding(
            padding: EdgeInsets.only(bottom: ds.space.x1),
            child: Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) SizedBox(width: ds.space.x1),
                  Expanded(child: row[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    this.label,
    this.icon,
    required this.semanticLabel,
    this.semanticHint,
    required this.onTap,
    this.onLongPress,
  });

  final String? label;
  final IconData? icon;
  final String semanticLabel;
  final String? semanticHint;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      button: true,
      label: semanticLabel,
      hint: semanticHint,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: ds.radii.buttonBorder),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Center(
              child: icon != null
                  ? DsIcon(icon!, size: 28, color: ds.colors.ink)
                  : Text(
                      label!,
                      style: YawmiType.tabular(
                        ds.type.headline.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Big amount readout for the keypad, e.g. "١٢٠٫٥ ج.م". A polite live
/// region, so TalkBack reads "المبلغ ١٢٠ ج.م" as it changes.
class DsAmountDisplay extends StatelessWidget {
  const DsAmountDisplay({
    super.key,
    required this.value,
    this.unit = '',
    this.placeholder = '٠',
  });

  /// Latin value from [DsNumericKeypad] ("120.5", "12.").
  final String value;
  final String unit;
  final String placeholder;

  /// `"12."` → `"١٢٫"`, `"120.5"` → `"١٢٠٫٥"`.
  static String format(String value) {
    if (value.endsWith('.')) {
      return '${arNum(value.substring(0, value.length - 1))}٫';
    }
    return arNum(value);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final empty = value.isEmpty;
    final text = empty ? placeholder : format(value);
    return Semantics(
      liveRegion: true,
      label: DsStrings.amount(text, unit),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: ds.type.numeralXl.copyWith(
                color: empty ? ds.colors.inkMuted : ds.colors.ink,
              ),
            ),
            if (unit.isNotEmpty)
              TextSpan(
                text: ' $unit',
                style: ds.type.title.copyWith(color: ds.colors.inkMuted),
              ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
