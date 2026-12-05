import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../ritual/energy_picker.dart';

/// Bottom of Today: the day's energy (B10) and its one-line note (B11).
///
/// Energy is asked in the evening ritual; here it is shown (and editable)
/// on a past day, or on the live day once it has a value. The note is
/// always there.
class DayReflectionCard extends StatelessWidget {
  const DayReflectionCard({
    super.key,
    required this.dateKey,
    required this.energy,
    required this.note,
    required this.showEnergy,
    required this.onEnergy,
    required this.onNote,
  });

  /// `yyyy-MM-dd` of the day shown: a new day gets a fresh note field.
  final String dateKey;
  final int? energy;
  final String? note;
  final bool showEnergy;

  /// Called with the tapped value; tapping the current value clears it.
  final ValueChanged<int?> onEnergy;
  final ValueChanged<String> onNote;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showEnergy) ...[
            const DsSectionTitle(RitualStrings.energyTitle),
            SizedBox(height: ds.space.x2),
            EnergyPicker(value: energy, onChanged: (v) => onEnergy(v == energy ? null : v)),
            SizedBox(height: ds.space.x3),
          ],
          DayNoteField(key: ValueKey('note-$dateKey'), note: note, onSave: onNote),
        ],
      ),
    );
  }
}

/// "ملاحظة اليوم…": one line that grows; saved [debounce] after the last
/// keystroke (UX §4.2), and right away when the field goes away (day
/// switch, leaving the screen) so nothing typed is lost.
class DayNoteField extends StatefulWidget {
  const DayNoteField({super.key, required this.note, required this.onSave});

  static const debounce = Duration(seconds: 1);

  final String? note;
  final ValueChanged<String> onSave;

  @override
  State<DayNoteField> createState() => _DayNoteFieldState();
}

class _DayNoteFieldState extends State<DayNoteField> {
  late final _controller = TextEditingController(text: widget.note ?? '');
  final _focus = FocusNode();
  Timer? _timer;

  @override
  void didUpdateWidget(DayNoteField old) {
    super.didUpdateWidget(old);
    // A refresh from the server: take it, unless the user is typing.
    final incoming = widget.note ?? '';
    if (!_focus.hasFocus && _timer == null && incoming != _controller.text) {
      _controller.text = incoming;
    }
  }

  void _onChanged(String _) {
    _timer?.cancel();
    _timer = Timer(DayNoteField.debounce, _flush);
  }

  void _flush() {
    _timer?.cancel();
    _timer = null;
    if (_controller.text.trim() != (widget.note ?? '').trim()) widget.onSave(_controller.text);
  }

  @override
  void dispose() {
    if (_timer != null) {
      _timer!.cancel();
      // Not synchronously: we are inside the tree's unmount, and saving
      // emits a new state that rebuilds the page. [onSave] carries the
      // date it was built for, so the text lands on the right day.
      final text = _controller.text;
      final save = widget.onSave;
      if (text.trim() != (widget.note ?? '').trim()) scheduleMicrotask(() => save(text));
    }
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('day-note-field'),
    controller: _controller,
    focusNode: _focus,
    minLines: 1,
    maxLines: 5,
    keyboardType: TextInputType.multiline,
    textInputAction: TextInputAction.newline,
    decoration: const InputDecoration(hintText: RitualStrings.noteHint),
    onChanged: _onChanged,
    onTapOutside: (_) => _focus.unfocus(),
  );
}
