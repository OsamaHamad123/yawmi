import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/custom_habit.dart';

/// What the habit sheet returns: a new title, or "remove it".
typedef HabitEdit = ({String? title, bool remove});

/// Add (current = null) or edit a custom habit. Null = dismissed.
Future<HabitEdit?> showHabitEditSheet(
  BuildContext context, {
  String? current,
  List<String> taken = const [],
}) => showDsSheet<HabitEdit>(
  context: context,
  title: current == null ? HabitsStrings.addTitle : HabitsStrings.editTitle,
  builder: (_) => HabitEditSheetBody(current: current, taken: taken),
);

class HabitEditSheetBody extends StatefulWidget {
  const HabitEditSheetBody({super.key, this.current, this.taken = const []});

  final String? current;

  /// Titles already in use: not offered as suggestions.
  final List<String> taken;

  @override
  State<HabitEditSheetBody> createState() => _HabitEditSheetBodyState();
}

class _HabitEditSheetBodyState extends State<HabitEditSheetBody> {
  late final _controller = TextEditingController(text: widget.current ?? '');
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final title = CustomHabit.cleanTitle(_controller.text);
    if (title == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop<HabitEdit>((title: title, remove: false));
  }

  void _pick(String s) {
    _controller.value = TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
    setState(() => _invalid = false);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ideas = widget.current == null
        ? HabitsStrings.suggestions.where((s) => !widget.taken.contains(s)).toList()
        : const <String>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('habit-title-field'),
          controller: _controller,
          autofocus: widget.current == null,
          maxLength: CustomHabit.maxTitleLength,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: HabitsStrings.fieldHint,
            counterText: '',
            errorText: _invalid ? HabitsStrings.titleInvalid : null,
          ),
          onSubmitted: (_) => _save(),
        ),
        if (ideas.isNotEmpty) ...[
          SizedBox(height: ds.space.x3),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final idea in ideas)
                DsChip(
                  label: idea,
                  selected: _controller.text == idea,
                  onSelected: (_) => _pick(idea),
                ),
            ],
          ),
        ],
        SizedBox(height: ds.space.x4),
        Row(
          children: [
            if (widget.current != null) ...[
              DsButton(
                key: const ValueKey('habit-remove'),
                label: HabitsStrings.remove,
                variant: DsButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop<HabitEdit>((title: null, remove: true)),
              ),
              SizedBox(width: ds.space.x2),
            ],
            Expanded(
              child: DsButton(
                key: const ValueKey('habit-save'),
                label: HabitsStrings.save,
                size: DsButtonSize.large,
                expand: true,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
