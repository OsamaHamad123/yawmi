import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import 'checkin_cubit.dart';
import 'checkin_state.dart';
import 'checkin_steps.dart';

/// H6: this week's open free tasks; the picked ones move to next week when
/// the check-in is finished. Optional: "تخطّي" until one is picked.
class CarryOverStep extends StatelessWidget {
  const CarryOverStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final cubit = context.read<CheckinCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StepTitle(WeekPlanStrings.carryTitle, note: WeekPlanStrings.carryNote),
        DsCard(
          padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final task in state.carryOptions)
                Builder(
                  builder: (context) {
                    final picked = state.carry.contains(task.id);
                    return Semantics(
                      checked: picked,
                      child: DsListRow(
                        key: ValueKey('carry-${task.id}'),
                        title: task.title,
                        onTap: () => cubit.toggleCarry(task.id),
                        leading: DsIcon(
                          picked ? DsIconsFill.checkCircle : DsIcons.circle,
                          size: 26,
                          color: picked ? c.primary : c.outline,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
