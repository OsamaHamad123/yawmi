import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/area.dart';
import '../../../roadmap/presentation/widgets/area_badge.dart';
import '../../domain/task.dart';

/// A free task row: checkbox, title, optional area, "من Claude" badge.
/// Swipe or long-press to delete.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.area,
    required this.onToggle,
    required this.onDelete,
  });

  final Task task;
  final Area? area;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  Future<bool> _confirm(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(WeekStrings.deleteTaskQ),
          content: Text(task.title),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.delete)),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dismissible(
      key: ValueKey('task-${task.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirm(context),
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.onErrorContainer),
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: CheckboxListTile(
          value: task.done,
          onChanged: (_) => onToggle(),
          controlAffinity: ListTileControlAffinity.leading,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: GestureDetector(
            onLongPress: () async {
              if (await _confirm(context)) onDelete();
            },
            child: Text(
              task.title,
              style: TextStyle(
                decoration: task.done ? TextDecoration.lineThrough : null,
                color: task.done ? theme.colorScheme.onSurfaceVariant : null,
              ),
            ),
          ),
          subtitle: (area == null && task.source != TaskSource.claude)
              ? null
              : Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (area != null) AreaBadge(area: area!, dense: true),
                    if (task.source == TaskSource.claude) const _ClaudeBadge(),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ClaudeBadge extends StatelessWidget {
  const _ClaudeBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        WeekStrings.fromClaude,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer),
      ),
    );
  }
}
