import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';

/// Result of the main-task sheet: the new text (null = clear it).
typedef MainTaskEdit = ({String? task});

/// Write / pick / clear the day's main task (02-features B7).
/// Resolves to null when dismissed without saving.
Future<MainTaskEdit?> showMainTaskSheet(
  BuildContext context, {
  required String? current,
  required List<String> ideas,
}) => showDsSheet<MainTaskEdit>(
  context: context,
  title: RitualStrings.mainTaskSheetTitle,
  builder: (_) => MainTaskSheetBody(current: current, ideas: ideas),
);

class MainTaskSheetBody extends StatefulWidget {
  const MainTaskSheetBody({super.key, required this.current, required this.ideas});

  final String? current;
  final List<String> ideas;

  @override
  State<MainTaskSheetBody> createState() => _MainTaskSheetBodyState();
}

class _MainTaskSheetBodyState extends State<MainTaskSheetBody> {
  late final _controller = TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop<MainTaskEdit>((task: _controller.text));

  void _pick(String idea) {
    _controller.value = TextEditingValue(
      text: idea,
      selection: TextSelection.collapsed(offset: idea.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ideas = widget.ideas.where((i) => i != widget.current).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('main-task-field'),
          controller: _controller,
          autofocus: widget.current == null && ideas.isEmpty,
          maxLength: DayLog.mainTaskMaxLength,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: RitualStrings.tomorrowHint, counterText: ''),
          onSubmitted: (_) => _save(),
        ),
        if (ideas.isNotEmpty) ...[
          SizedBox(height: ds.space.x4),
          Text(
            RitualStrings.fromThisWeek,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x2),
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
                key: const ValueKey('main-task-clear'),
                label: RitualStrings.mainTaskClear,
                variant: DsButtonVariant.ghost,
                onPressed: () => Navigator.of(context).pop<MainTaskEdit>((task: null)),
              ),
              SizedBox(width: ds.space.x2),
            ],
            Expanded(
              child: DsButton(
                key: const ValueKey('main-task-save'),
                label: RitualStrings.mainTaskSave,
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
