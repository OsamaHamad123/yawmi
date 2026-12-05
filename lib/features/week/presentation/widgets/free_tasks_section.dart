import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../week_cubit.dart';
import '../week_state.dart';
import 'add_task_sheet.dart';
import 'task_tile.dart';

/// "مهام إضافية": free tasks of this week + add button.
class FreeTasksSection extends StatelessWidget {
  const FreeTasksSection({super.key, required this.state});

  final WeekState state;

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<WeekCubit>();
    final result = await showAddTaskSheet(context, state.activeAreas);
    if (result != null) await cubit.addTask(result.title, areaId: result.areaId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<WeekCubit>();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  WeekStrings.tasksTitle,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () => _add(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text(WeekStrings.addTask),
              ),
            ],
          ),
          if (state.tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                WeekStrings.noTasks,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          for (final task in state.tasks)
            TaskTile(
              key: ValueKey(task.id),
              task: task,
              area: state.areaById(task.areaId),
              onToggle: () => cubit.toggleTask(task),
              onDelete: () {
                cubit.deleteTask(task.id);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text(WeekStrings.taskDeleted)));
              },
            ),
        ],
      ),
    );
  }
}
