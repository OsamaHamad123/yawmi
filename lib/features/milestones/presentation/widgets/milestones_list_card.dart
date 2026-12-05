import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../milestones_cubit.dart';
import 'milestone_texts.dart';

/// Stats: every milestone reached so far, newest first, with its date.
/// Nothing at all until the first one.
class MilestonesListCard extends StatelessWidget {
  const MilestonesListCard({super.key, this.cubit});

  /// Injectable for tests; defaults to a fresh `sl<MilestonesCubit>()`.
  final MilestonesCubit Function()? cubit;

  @override
  Widget build(BuildContext context) {
    final create = cubit ?? (sl.isRegistered<MilestonesCubit>() ? sl.get<MilestonesCubit> : null);
    if (create == null) return const SizedBox.shrink();
    return BlocProvider<MilestonesCubit>(
      create: (_) {
        final c = create();
        unawaited(c.load());
        return c;
      },
      child: BlocBuilder<MilestonesCubit, MilestonesState>(
        builder: (context, s) {
          if (s.reached.isEmpty) return const SizedBox.shrink();
          final ds = context.ds;
          final c = ds.colors;
          return Padding(
            padding: EdgeInsets.only(top: ds.space.x3),
            child: DsCard(
              title: MilestoneStrings.listTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final m in s.reached)
                    Padding(
                      padding: EdgeInsets.only(bottom: ds.space.x2),
                      child: Row(
                        children: [
                          DsIcon(DsIcons.plant, size: 18, color: c.primary),
                          SizedBox(width: ds.space.x2),
                          Expanded(child: Text(MilestoneTexts.title(m.id), style: ds.type.body)),
                          Text(
                            OnboardingStrings.date(m.reachedOn),
                            style: ds.type.caption.copyWith(color: c.inkMuted),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
