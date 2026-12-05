import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../focus_cubit.dart';

/// E3: "فكرة/مشتت" → one line, save, back to the timer.
Future<void> showDistractionSheet(
  BuildContext context,
  FocusCubit cubit,
) async {
  final saved = await showDsSheet<bool>(
    context: context,
    title: FocusStrings.distraction,
    builder: (_) => _DistractionInput(onSave: cubit.addDistraction),
  );
  if ((saved ?? false) && context.mounted) {
    DsHaptics.log();
    showDsUndoSnackBar(context, message: FocusStrings.distractionSaved);
  }
}

class _DistractionInput extends StatefulWidget {
  const _DistractionInput({required this.onSave});

  final Future<void> Function(String line) onSave;

  @override
  State<_DistractionInput> createState() => _DistractionInputState();
}

class _DistractionInputState extends State<_DistractionInput> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final line = _text.text.trim();
    if (line.isEmpty) return Navigator.of(context).pop(false);
    await widget.onSave(line);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('focus-distraction-input'),
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: FocusStrings.distractionHint,
          ),
          onSubmitted: (_) => _submit(),
        ),
        SizedBox(height: ds.space.x4),
        DsButton(
          key: const ValueKey('focus-distraction-save'),
          label: FocusStrings.save,
          size: DsButtonSize.large,
          expand: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}
