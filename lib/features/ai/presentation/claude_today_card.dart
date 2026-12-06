import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../domain/ai_note.dart';
import 'ai_notes_cubit.dart';

/// Today: Claude's plan for the day (written last night) and the morning
/// line after a broken streak, plus "وصلك جواب" when an answer arrived.
/// Nothing when Claude has nothing for this date.
class ClaudeTodayCard extends StatelessWidget {
  const ClaudeTodayCard({
    super.key,
    required this.date,
    required this.hasMainTask,
    required this.onUseMainTask,
    this.cubit,
  });

  final DateTime date;

  /// The day already has a main task: no "خلّيها مهمتي" button.
  final bool hasMainTask;
  final Future<void> Function(String task) onUseMainTask;

  /// Injectable for tests; defaults to `sl<AiNotesCubit>()` when registered.
  final AiNotesCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final c = cubit ?? (sl.isRegistered<AiNotesCubit>() ? sl<AiNotesCubit>() : null);
    if (c == null) return const SizedBox.shrink();
    return BlocBuilder<AiNotesCubit, AiNotesState>(
      bloc: c,
      builder: (context, state) {
        final notes = AiNotes.forToday(state.notes, date);
        final unread = AiNotes.unreadAnswers(state.notes);
        if (notes.isEmpty && unread == 0) return const SizedBox.shrink();
        final ds = context.ds;
        return Padding(
          padding: EdgeInsetsDirectional.only(top: ds.space.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final n in notes) ...[
                _NoteCard(
                  note: n,
                  showUse: !hasMainTask && n.mainTask != null,
                  onUse: () async {
                    await onUseMainTask(n.mainTask!);
                    if (context.mounted) {
                      showDsUndoSnackBar(context, message: AiStrings.mainTaskSet);
                    }
                  },
                  onDismiss: () => unawaited(c.dismiss(n)),
                ),
                SizedBox(height: ds.space.x3),
              ],
              if (unread > 0)
                DsCard(
                  key: const ValueKey('claude-unread'),
                  padding: EdgeInsets.zero,
                  child: DsListRow(
                    title: AiStrings.unread(unread),
                    subtitle: AiStrings.askTitle,
                    leadingIcon: DsIcons.chatCircleDots,
                    onTap: () => context.push(Routes.ask),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.showUse,
    required this.onUse,
    required this.onDismiss,
  });

  final AiNote note;
  final bool showUse;
  final VoidCallback onUse;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final heading =
        note.title ?? (note.kind == AiNoteKind.nudge ? AiStrings.nudge : AiStrings.todayPlan);
    return DsCard(
      key: ValueKey('claude-note-${note.id}'),
      color: ds.colors.primarySoft,
      title: '$heading · ${AiStrings.from}',
      trailing: DsIconButton(
        icon: DsIcons.x,
        semanticLabel: AiStrings.dismissSemantics,
        size: 40,
        iconSize: 20,
        onPressed: onDismiss,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note.mainTask case final task?) ...[
            Text(AiStrings.mainTask, style: ds.type.caption.copyWith(color: ds.colors.inkMuted)),
            Text(task, style: ds.type.bodyL),
            SizedBox(height: ds.space.x2),
          ],
          Text(note.body, style: ds.type.body),
          if (showUse) ...[
            SizedBox(height: ds.space.x3),
            DsButton(
              key: const ValueKey('claude-use-main-task'),
              label: AiStrings.useAsMainTask,
              icon: DsIcons.target,
              variant: DsButtonVariant.secondary,
              onPressed: onUse,
            ),
          ],
        ],
      ),
    );
  }
}
