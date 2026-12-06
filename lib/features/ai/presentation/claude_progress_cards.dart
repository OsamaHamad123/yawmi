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

/// Progress → ملخّص: "اسأل دأب", Claude's open plan suggestions (accept /
/// keep) and the patterns it noticed. Each part hides when empty.
class ClaudeProgressCards extends StatelessWidget {
  const ClaudeProgressCards({super.key, this.cubit});

  final AiNotesCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final c = cubit ?? (sl.isRegistered<AiNotesCubit>() ? sl<AiNotesCubit>() : null);
    if (c == null) return const SizedBox.shrink();
    final ds = context.ds;
    final gap = SizedBox(height: ds.space.x3);
    return BlocBuilder<AiNotesCubit, AiNotesState>(
      bloc: c,
      builder: (context, state) {
        final insights = AiNotes.insights(state.notes);
        final changes = AiNotes.planChanges(state.notes);
        final unread = AiNotes.unreadAnswers(state.notes);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsCard(
              key: const ValueKey('ask-daab-entry'),
              padding: EdgeInsets.zero,
              child: DsListRow(
                title: AiStrings.askTitle,
                subtitle: unread > 0 ? AiStrings.unread(unread) : AiStrings.askEntry,
                leadingIcon: DsIcons.chatCircleDots,
                trailing: const DsIcon(DsIcons.caretRight, size: 20),
                onTap: () => context.push(Routes.ask),
              ),
            ),
            gap,
            for (final n in changes) ...[_PlanChangeCard(note: n, cubit: c), gap],
            if (insights.isNotEmpty) ...[
              DsCard(
                key: const ValueKey('claude-insights'),
                title: AiStrings.insightsTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, n) in insights.indexed) ...[
                      if (i > 0) SizedBox(height: ds.space.x3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsetsDirectional.only(top: ds.space.x1),
                            child: DsIcon(DsIcons.lightbulb, size: 20, color: ds.colors.primary),
                          ),
                          SizedBox(width: ds.space.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (n.title case final t?) Text(t, style: ds.type.label),
                                Text(n.body, style: ds.type.body),
                              ],
                            ),
                          ),
                          DsIconButton(
                            icon: DsIcons.x,
                            semanticLabel: AiStrings.insightHide,
                            size: 40,
                            iconSize: 18,
                            onPressed: () => unawaited(c.dismiss(n)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              gap,
            ],
          ],
        );
      },
    );
  }
}

class _PlanChangeCard extends StatelessWidget {
  const _PlanChangeCard({required this.note, required this.cubit});

  final AiNote note;
  final AiNotesCubit cubit;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      key: ValueKey('claude-plan-${note.id}'),
      color: ds.colors.primarySoft,
      title: note.title ?? AiStrings.planChangeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(note.body, style: ds.type.body),
          if (note.tasks.isNotEmpty) ...[
            SizedBox(height: ds.space.x2),
            for (final t in note.tasks) Text('• ${t.title}', style: ds.type.body),
            SizedBox(height: ds.space.x1),
            Text(
              AiStrings.acceptAdds(note.tasks.length),
              style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
            ),
          ],
          SizedBox(height: ds.space.x3),
          Row(
            children: [
              Expanded(
                child: DsButton(
                  key: ValueKey('claude-plan-accept-${note.id}'),
                  label: AiStrings.accept,
                  icon: DsIcons.check,
                  expand: true,
                  onPressed: () async {
                    await cubit.accept(note);
                    if (context.mounted && note.tasks.isNotEmpty) {
                      showDsUndoSnackBar(context, message: AiStrings.accepted);
                    }
                  },
                ),
              ),
              SizedBox(width: ds.space.x2),
              Expanded(
                child: DsButton(
                  label: AiStrings.reject,
                  variant: DsButtonVariant.secondary,
                  expand: true,
                  onPressed: () => unawaited(cubit.dismiss(note)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
