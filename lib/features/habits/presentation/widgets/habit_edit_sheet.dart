import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/custom_habit.dart';

/// What the habit sheet returns: a new title + schedule, or "remove it".
/// [target] null = a yes/no habit.
typedef HabitEdit = ({String? title, bool remove, int weekdays, int? target});

/// Add (current = null) or edit a custom habit. Null = dismissed.
Future<HabitEdit?> showHabitEditSheet(
  BuildContext context, {
  String? current,
  int weekdays = CustomHabit.everyDay,
  int? target,
  List<String> taken = const [],
}) => showDsSheet<HabitEdit>(
  context: context,
  title: current == null ? HabitsStrings.addTitle : HabitsStrings.editTitle,
  builder: (_) =>
      HabitEditSheetBody(current: current, weekdays: weekdays, target: target, taken: taken),
);

class HabitEditSheetBody extends StatefulWidget {
  const HabitEditSheetBody({
    super.key,
    this.current,
    this.weekdays = CustomHabit.everyDay,
    this.target,
    this.taken = const [],
  });

  final String? current;
  final int weekdays;
  final int? target;

  /// Titles already in use: not offered as suggestions.
  final List<String> taken;

  @override
  State<HabitEditSheetBody> createState() => _HabitEditSheetBodyState();
}

class _HabitEditSheetBodyState extends State<HabitEditSheetBody> {
  late final _controller = TextEditingController(text: widget.current ?? '');
  late int _weekdays = widget.weekdays;
  late bool _counted = widget.target != null;
  late int _target = widget.target ?? _defaultTarget;
  bool _invalid = false;

  static const _defaultTarget = 10;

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
    Navigator.of(context).pop<HabitEdit>((
      title: title,
      remove: false,
      weekdays: _weekdays,
      target: _counted ? _target : null,
    ));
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
        Text(HabitsStrings.daysLabel, style: ds.type.label),
        SizedBox(height: ds.space.x2),
        Wrap(
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (var i = 0; i < 7; i++)
              DsChip(
                key: ValueKey('habit-day-$i'),
                label: HabitsStrings.weekdayNames[i],
                selected: _weekdays & (1 << i) != 0,
                // At least one day: the last one can't be switched off.
                onSelected: (on) {
                  final next = on ? _weekdays | (1 << i) : _weekdays & ~(1 << i);
                  if (next != 0) setState(() => _weekdays = next);
                },
              ),
          ],
        ),
        SizedBox(height: ds.space.x3),
        DsChip(
          key: const ValueKey('habit-count-toggle'),
          label: HabitsStrings.countToggle,
          selected: _counted,
          onSelected: (on) => setState(() => _counted = on),
        ),
        if (_counted) ...[
          SizedBox(height: ds.space.x2),
          Text(HabitsStrings.targetLabel, style: ds.type.label),
          DsStepper(
            key: const ValueKey('habit-target'),
            value: _target,
            min: 1,
            max: CustomHabit.maxTarget,
            label: HabitsStrings.targetLabel,
            onChanged: (v) => setState(() => _target = v),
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
                onPressed: () => Navigator.of(context)
                    .pop<HabitEdit>((title: null, remove: true, weekdays: _weekdays, target: null)),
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
