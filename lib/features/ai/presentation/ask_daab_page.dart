import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/ai_note.dart';
import 'ai_notes_cubit.dart';

/// "اسأل دأب": a question about your own data, answered by Claude on the
/// next run (every two hours). Not a chat: one question, one answer card.
class AskDaabPage extends StatefulWidget {
  const AskDaabPage({super.key, this.cubit});

  final AiNotesCubit? cubit;

  @override
  State<AskDaabPage> createState() => _AskDaabPageState();
}

class _AskDaabPageState extends State<AskDaabPage> {
  late final AiNotesCubit _cubit = widget.cubit ?? sl<AiNotesCubit>();
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.refresh().then((_) => _cubit.markAnswersSeen()));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final q = _text.text.trim();
    if (q.isEmpty) return;
    final ok = await _cubit.ask(q);
    if (!mounted) return;
    if (ok) _text.clear();
    showDsUndoSnackBar(context, message: ok ? AiStrings.askSent : AiStrings.askFailed);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Scaffold(
      backgroundColor: ds.colors.bg,
      appBar: AppBar(title: const Text(AiStrings.askTitle)),
      body: BlocBuilder<AiNotesCubit, AiNotesState>(
        bloc: _cubit,
        builder: (context, state) {
          final answers = AiNotes.answers(state.notes);
          return ListView(
            padding: EdgeInsetsDirectional.all(ds.space.screen),
            children: [
              TextField(
                key: const ValueKey('ask-daab-input'),
                controller: _text,
                maxLength: 300,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(hintText: AiStrings.askHint, counterText: ''),
                onSubmitted: (_) => unawaited(_send()),
              ),
              SizedBox(height: ds.space.x2),
              DsButton(
                key: const ValueKey('ask-daab-send'),
                label: AiStrings.askSend,
                icon: DsIcons.sparkle,
                size: DsButtonSize.large,
                expand: true,
                loading: state.ask == AskStatus.sending,
                onPressed: state.ask == AskStatus.sending ? null : () => unawaited(_send()),
              ),
              SizedBox(height: ds.space.x2),
              Text(
                AiStrings.askHow,
                textAlign: TextAlign.center,
                style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
              ),
              SizedBox(height: ds.space.x4),
              for (final p in state.pending) ...[
                DsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(p.text, style: ds.type.bodyL),
                      SizedBox(height: ds.space.x1),
                      Text(
                        AiStrings.askPending,
                        style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: ds.space.x3),
              ],
              for (final a in answers) ...[
                DsCard(
                  key: ValueKey('ask-answer-${a.id}'),
                  title: a.question ?? a.title,
                  child: Text(a.body, style: ds.type.body),
                ),
                SizedBox(height: ds.space.x3),
              ],
              if (state.pending.isEmpty && answers.isEmpty)
                Text(
                  AiStrings.askEmpty,
                  textAlign: TextAlign.center,
                  style: ds.type.body.copyWith(color: ds.colors.inkMuted),
                ),
            ],
          );
        },
      ),
    );
  }
}
