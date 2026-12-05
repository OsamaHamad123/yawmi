import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/area.dart';

/// Result of the add-task sheet.
typedef NewTask = ({String title, String? areaId});

/// DS bottom sheet: a text field + optional area chips (default: none).
/// Used by the Week tab and the (+) quick-log "مهمة".
Future<NewTask?> showAddTaskSheet(BuildContext context, List<Area> areas) => showDsSheet<NewTask>(
  context: context,
  title: WeekStrings.addTask,
  builder: (_) => AddTaskForm(areas: areas),
);

class AddTaskForm extends StatefulWidget {
  const AddTaskForm({super.key, required this.areas});

  final List<Area> areas;

  @override
  State<AddTaskForm> createState() => _AddTaskFormState();
}

class _AddTaskFormState extends State<AddTaskForm> {
  final _title = TextEditingController();
  String? _areaId;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    Navigator.pop<NewTask>(context, (title: title, areaId: _areaId));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _title,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: WeekStrings.taskHint),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.areas.isNotEmpty) ...[
          SizedBox(height: ds.space.x4),
          Text(WeekStrings.areaOptional, style: ds.type.label.copyWith(color: ds.colors.inkMuted)),
          SizedBox(height: ds.space.x2),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              DsChip(
                label: WeekStrings.noArea,
                selected: _areaId == null,
                onSelected: (_) => setState(() => _areaId = null),
              ),
              for (final a in widget.areas)
                DsChip(
                  label: a.nameAr,
                  areaId: a.id,
                  selected: _areaId == a.id,
                  onSelected: (on) => setState(() => _areaId = on ? a.id : null),
                ),
            ],
          ),
        ],
        SizedBox(height: ds.space.x5),
        DsButton(
          label: WeekStrings.add,
          icon: DsIcons.plus,
          expand: true,
          onPressed: _title.text.trim().isEmpty ? null : _submit,
        ),
      ],
    );
  }
}
