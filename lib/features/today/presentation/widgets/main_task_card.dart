import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

/// The day's one main task (02-features B7): a check toggle + the line.
/// Tap the line to edit it. Empty on the live day: "شو أهم شي اليوم؟".
/// Hidden on a past day that had none (nothing to show or fix there).
class MainTaskCard extends StatelessWidget {
  const MainTaskCard({
    super.key,
    required this.task,
    required this.done,
    required this.live,
    required this.onEdit,
    required this.onToggle,
    this.onStartFocus,
  });

  final String? task;
  final bool done;
  final bool live;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  /// Set on the live day: a "start a session" button that opens the focus
  /// timer (which offers this task as the session goal).
  final VoidCallback? onStartFocus;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final task = this.task;
    if (task == null && !live) return const SizedBox.shrink();

    if (task == null) {
      return DsCard(
        padding: EdgeInsets.zero,
        child: DsListRow(
          key: const ValueKey('main-task-empty'),
          leadingIcon: DsIcons.target,
          title: RitualStrings.mainTaskEmpty,
          subtitle: RitualStrings.mainTaskTitle,
          trailing: ExcludeSemantics(child: DsIcon(DsIconsBold.plus, size: 20, color: c.primary)),
          onTap: onEdit,
        ),
      );
    }

    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x2),
      child: Row(
        children: [
          DsIconButton(
            key: const ValueKey('main-task-toggle'),
            icon: done ? DsIconsFill.checkCircle : DsIcons.circle,
            color: done ? c.primary : c.inkMuted,
            semanticLabel: done ? RitualStrings.markUndone : RitualStrings.markDone,
            selected: done,
            haptic: DsHaptic.log,
            onPressed: onToggle,
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: RitualStrings.mainTaskSemantics(task, done: done),
              excludeSemantics: true,
              child: InkWell(
                key: const ValueKey('main-task-edit'),
                onTap: onEdit,
                borderRadius: ds.radii.cardBorder,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: ds.space.frequentTouch),
                  child: Padding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: ds.space.x2,
                      vertical: ds.space.x2,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          RitualStrings.mainTaskTitle,
                          style: ds.type.caption.copyWith(color: c.inkMuted),
                        ),
                        Text(
                          task,
                          style: ds.type.bodyL.copyWith(
                            color: done ? c.inkMuted : c.ink,
                            decoration: done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (onStartFocus case final start? when !done)
            DsIconButton(
              key: const ValueKey('main-task-focus'),
              icon: DsIcons.timer,
              color: c.primary,
              semanticLabel: RitualStrings.startFocus,
              onPressed: start,
            ),
        ],
      ),
    );
  }
}
