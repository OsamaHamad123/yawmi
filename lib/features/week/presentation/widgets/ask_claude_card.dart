import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../week_state.dart';

/// "خلّي Claude يراجع أسبوعك": the on-demand weekly review (AI track).
/// One secondary button, a short line on what it does, and the error line
/// when the last try failed.
class AskClaudeCard extends StatelessWidget {
  const AskClaudeCard({super.key, required this.status, required this.onAsk});

  final AiReviewStatus status;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final working = status == AiReviewStatus.working;
    final requested = status == AiReviewStatus.requested;
    final failed = status == AiReviewStatus.failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsButton(
          key: const ValueKey('ask-claude'),
          label: switch (status) {
            AiReviewStatus.working => WeekStrings.askClaudeWorking,
            AiReviewStatus.requested => WeekStrings.askClaudeRequested,
            _ => WeekStrings.askClaude,
          },
          icon: DsIcons.sparkle,
          variant: DsButtonVariant.secondary,
          loading: working,
          expand: true,
          onPressed: working || requested ? null : onAsk,
        ),
        SizedBox(height: ds.space.x2),
        Semantics(
          liveRegion: failed || requested,
          child: Text(
            failed
                ? WeekStrings.askClaudeFailed
                : requested
                ? WeekStrings.askClaudeRequestedHint
                : WeekStrings.askClaudeHint,
            textAlign: TextAlign.center,
            style: ds.type.caption.copyWith(color: failed ? ds.colors.error : ds.colors.inkMuted),
          ),
        ),
      ],
    );
  }
}
