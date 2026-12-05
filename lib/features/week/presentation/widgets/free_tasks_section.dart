import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/task.dart';
import '../week_cubit.dart';
import '../week_state.dart';
import 'add_task_sheet.dart';

/// "مهام إضافية": this week's free tasks. Tap = check, swipe = delete with
/// undo (no confirm dialog: undo is the safety net). An open task can be
/// moved to next week (H3), also with undo.
class FreeTasksSection extends StatelessWidget {
  const FreeTasksSection({super.key, required this.state});

  final WeekState state;

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<WeekCubit>();
    final result = await showAddTaskSheet(context, state.activeAreas);
    if (result != null) await cubit.addTask(result.title, areaId: result.areaId);
  }

  void _delete(BuildContext context, Task task) {
    final cubit = context.read<WeekCubit>();
    cubit.deleteTask(task.id);
    showDsUndoSnackBar(
      context,
      message: WeekStrings.taskDeleted,
      onUndo: () => cubit.restoreTask(task),
    );
  }

  Future<void> _move(BuildContext context, Task task) async {
    final cubit = context.read<WeekCubit>();
    // The snackbar comes after the write, so an undo can't overtake it.
    await cubit.moveTaskToNextWeek(task);
    if (!context.mounted) return;
    showDsUndoSnackBar(
      context,
      message: WeekPlanStrings.movedToNext,
      onUndo: () => cubit.undoMoveTask(task),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<WeekCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x1),
          child: DsSectionTitle(
            WeekStrings.tasksTitle,
            actionLabel: WeekStrings.add,
            onAction: () => _add(context),
          ),
        ),
        SizedBox(height: ds.space.x2),
        DsCard(
          padding: EdgeInsetsDirectional.symmetric(
            vertical: ds.space.x2,
            horizontal: state.tasks.isEmpty ? ds.space.x4 : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.tasks.isEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
                  child: Text(
                    WeekStrings.noTasks,
                    style: ds.type.body.copyWith(color: ds.colors.inkMuted),
                  ),
                ),
              for (final task in state.tasks)
                _TaskRow(
                  key: ValueKey(task.id),
                  task: task,
                  areaName: state.areaById(task.areaId)?.nameAr,
                  onToggle: () => cubit.toggleTask(task),
                  onDelete: () => _delete(context, task),
                  onMove: () => _move(context, task),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    super.key,
    required this.task,
    required this.areaName,
    required this.onToggle,
    required this.onDelete,
    required this.onMove,
  });

  final Task task;
  final String? areaName;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final fromClaude = task.source == TaskSource.claude;
    final subtitle = [?areaName, if (fromClaude) WeekStrings.fromClaude].join(' · ');
    return Semantics(
      checked: task.done,
      hint: task.done ? WeekStrings.markOpen : WeekStrings.markDone,
      child: DsListRow(
        title: task.title,
        subtitle: subtitle.isEmpty ? null : subtitle,
        deleteKey: ValueKey('task-${task.id}'),
        onDelete: onDelete,
        onTap: () {
          if (!task.done) DsHaptics.log();
          onToggle();
        },
        leading: DsIcon(
          task.done ? DsIconsFill.checkCircle : DsIcons.circle,
          size: 26,
          color: task.done ? c.success : c.outline,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (fromClaude)
              DsIcon(
                DsIcons.sparkle,
                size: 18,
                color: c.primary,
                semanticLabel: WeekStrings.fromClaudeA11y,
              ),
            // Done tasks stay in the week they were done in.
            if (!task.done)
              DsIconButton(
                key: ValueKey('move-${task.id}'),
                icon: DsIcons.arrowRight,
                iconSize: 20,
                color: c.inkMuted,
                semanticLabel: WeekPlanStrings.moveToNext,
                onPressed: onMove,
              ),
          ],
        ),
      ),
    );
  }
}
