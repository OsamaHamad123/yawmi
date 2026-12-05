import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/khatma.dart';

/// "أنا في صفحة…": in-sheet keypad (no system keyboard), 1..604.
/// Returns the page, or null when dismissed.
Future<int?> showSetPageSheet(BuildContext context, {int? current}) => showDsSheet<int>(
  context: context,
  title: QuranStrings.setPositionTitle,
  builder: (_) => SetPageForm(current: current),
);

/// The sheet body; public so widget tests can pump it without a route.
class SetPageForm extends StatefulWidget {
  const SetPageForm({super.key, this.current});

  final int? current;

  @override
  State<SetPageForm> createState() => _SetPageFormState();
}

class _SetPageFormState extends State<SetPageForm> {
  late String _value = widget.current?.toString() ?? '';

  int? get _page {
    final v = int.tryParse(_value);
    return (v == null || v < 1 || v > Khatma.pages) ? null : v;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final page = _page;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsAmountDisplay(value: _value),
        SizedBox(height: ds.space.x1),
        Text(
          QuranStrings.pageHint,
          textAlign: TextAlign.center,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x3),
        DsNumericKeypad(
          value: _value,
          allowDecimal: false,
          maxIntegerDigits: 3,
          onChanged: (v) => setState(() => _value = v),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          key: const ValueKey('khatma-save-page'),
          label: QuranStrings.savePosition,
          expand: true,
          size: DsButtonSize.large,
          onPressed: page == null ? null : () => Navigator.of(context).pop(page),
        ),
      ],
    );
  }
}
