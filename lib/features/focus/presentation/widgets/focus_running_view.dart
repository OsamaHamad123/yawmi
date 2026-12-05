import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import 'distraction_sheet.dart';

/// The countdown: goal, ring, end time, and the three actions. The
/// distraction button is the biggest one after the ring on purpose: the
/// plan's rule is "write it down and go back", it must cost one tap.
class FocusRunningView extends StatelessWidget {
  const FocusRunningView({super.key, required this.state});

  final FocusState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = state;
    final session = s.session!;
    final paused = s.phase == FocusPhase.paused;
    final cubit = context.read<FocusCubit>();
    final ringSize = (MediaQuery.sizeOf(context).width * 0.66).clamp(
      180.0,
      280.0,
    );
    return ListView(
      padding: EdgeInsetsDirectional.all(ds.space.screen),
      children: [
        Text(
          session.goal.isEmpty ? FocusStrings.noGoal : session.goal,
          textAlign: TextAlign.center,
          style: ds.type.title.copyWith(
            color: session.goal.isEmpty ? c.inkMuted : c.ink,
          ),
        ),
        SizedBox(height: ds.space.x6),
        Center(
          child: DsProgressRing(
            value: s.progress,
            size: ringSize,
            strokeWidth: 12,
            color: paused ? c.inkMuted : c.primary,
            semanticLabel: FocusStrings.title,
            semanticValue: FocusStrings.remainingSemantics(
              s.remaining.inMinutes + 1,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  FocusStrings.countdown(s.remaining),
                  key: const ValueKey('focus-countdown'),
                  style: ds.type.numeric(ds.type.numeralXl),
                ),
                Text(
                  paused
                      ? FocusStrings.paused
                      : FocusStrings.endsAt(
                          FocusStrings.clock(session.endsAt!),
                        ),
                  style: ds.type.caption.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: ds.space.x8),
        DsButton(
          key: const ValueKey('focus-distraction'),
          label: FocusStrings.distraction,
          icon: DsIcons.notePencil,
          variant: DsButtonVariant.secondary,
          size: DsButtonSize.large,
          expand: true,
          onPressed: () => showDistractionSheet(context, cubit),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          key: const ValueKey('focus-pause'),
          label: paused ? FocusStrings.resume : FocusStrings.pause,
          icon: paused ? DsIcons.play : DsIcons.pause,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.selection,
          onPressed: paused ? cubit.resume : cubit.pause,
        ),
        SizedBox(height: ds.space.x2),
        DsButton(
          key: const ValueKey('focus-stop'),
          label: FocusStrings.stop,
          variant: DsButtonVariant.ghost,
          expand: true,
          onPressed: () => _confirmStop(context, cubit),
        ),
      ],
    );
  }

  Future<void> _confirmStop(BuildContext context, FocusCubit cubit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(FocusStrings.stopTitle),
        content: const Text(FocusStrings.stopBody),
        actions: [
          DsButton(
            label: FocusStrings.keepGoing,
            variant: DsButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          DsButton(
            key: const ValueKey('focus-stop-confirm'),
            label: FocusStrings.stopConfirm,
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.stop();
  }
}
