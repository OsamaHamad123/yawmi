import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/area.dart';

/// Result of the add-task sheet.
typedef NewTask = ({String title, String? areaId});

/// Bottom sheet: a text field + optional area dropdown.
Future<NewTask?> showAddTaskSheet(BuildContext context, List<Area> areas) =>
    showModalBottomSheet<NewTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddTaskSheet(areas: areas),
    );

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet({required this.areas});

  final List<Area> areas;

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _title = TextEditingController();
  String? _areaId;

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
  Widget build(BuildContext context) => Padding(
    // Keep the field above the keyboard.
    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(WeekStrings.addTask, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: WeekStrings.taskHint),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          initialValue: _areaId,
          decoration: const InputDecoration(labelText: WeekStrings.areaOptional),
          items: [
            const DropdownMenuItem<String?>(child: Text(WeekStrings.noArea)),
            for (final a in widget.areas)
              DropdownMenuItem<String?>(value: a.id, child: Text(a.nameAr)),
          ],
          onChanged: (v) => setState(() => _areaId = v),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text(S.save),
        ),
      ],
    ),
  );
}
