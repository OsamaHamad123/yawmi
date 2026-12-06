import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/focus_ramp.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import 'distraction_list.dart';

/// Before a session: length (defaults to this week's step of the plan's
/// ramp, editable), the "session goal" line, and the plan's 2-minute
/// protocol in one line.
class FocusSetupView extends StatefulWidget {
  const FocusSetupView({super.key, required this.state});

  final FocusState state;

  @override
  State<FocusSetupView> createState() => _FocusSetupViewState();
}

class _FocusSetupViewState extends State<FocusSetupView> {
  late final _goal = TextEditingController(text: widget.state.goal);

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = widget.state;
    final cubit = context.read<FocusCubit>();
    return ListView(
      padding: EdgeInsetsDirectional.all(ds.space.screen),
      children: [
        Text(
          FocusStrings.weekTarget(s.week, s.weekMinutes),
          style: ds.type.label.copyWith(color: c.inkMuted),
        ),
        SizedBox(height: ds.space.x1),
        Text(
          FocusStrings.todayCount(s.sessionsToday, s.sessionsTarget),
          style: ds.type.label.copyWith(color: c.inkMuted),
        ),
        SizedBox(height: ds.space.x5),
        DsStepper(
          key: const ValueKey('focus-minutes'),
          value: s.minutes,
          label: FocusStrings.durationSemantics,
          unit: FocusStrings.durationLabel,
          min: FocusRamp.minMinutes,
          max: FocusRamp.maxMinutes,
          step: FocusRamp.stepMinutes,
          format: FocusStrings.minutes,
          onChanged: cubit.setMinutes,
        ),
        SizedBox(height: ds.space.x5),
        Text(FocusStrings.goalLabel, style: ds.type.label),
        SizedBox(height: ds.space.x2),
        TextField(
          key: const ValueKey('focus-goal'),
          controller: _goal,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: FocusStrings.goalHint),
          onChanged: cubit.setGoal,
        ),
        if (cubit.goalSuggestion case final task?) ...[
          SizedBox(height: ds.space.x2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DsChip(
              key: const ValueKey('focus-goal-main-task'),
              label: FocusStrings.useMainTask(task),
              icon: DsIcons.target,
              onSelected: (_) {
                _goal.text = task;
                cubit.setGoal(task);
              },
            ),
          ),
        ],
        SizedBox(height: ds.space.x3),
        Text(FocusStrings.protocol, style: ds.type.caption.copyWith(color: c.inkMuted)),
        SizedBox(height: ds.space.x5),
        DsButton(
          key: const ValueKey('focus-start'),
          label: FocusStrings.start,
          icon: DsIcons.play,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: () {
            FocusScope.of(context).unfocus();
            cubit.start();
          },
        ),
        if (s.distractions.isNotEmpty) ...[
          SizedBox(height: ds.space.x6),
          DistractionList(lines: s.distractions),
        ],
      ],
    );
  }
}
