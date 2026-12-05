import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../milestones_cubit.dart';
import 'milestone_texts.dart';

/// Today: one calm card when a milestone was just reached (D2). Plain
/// surface, a small sprout-like leaf in primary, one line and "تمام".
/// No confetti, no amber: the brand celebrates small ("تمّ." > "رائع!!!").
class MilestoneCard extends StatefulWidget {
  const MilestoneCard({super.key, this.cubit});

  /// Injectable for tests; defaults to `sl<MilestonesCubit>()`.
  final MilestonesCubit? cubit;

  @override
  State<MilestoneCard> createState() => _MilestoneCardState();
}

class _MilestoneCardState extends State<MilestoneCard> {
  MilestonesCubit? _cubit;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit;
    if (_cubit == null && sl.isRegistered<MilestonesCubit>()) {
      _cubit = sl<MilestonesCubit>();
      _owns = true;
    }
    if (_owns) unawaited(_cubit!.load());
  }

  @override
  void dispose() {
    if (_owns) unawaited(_cubit!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<MilestonesCubit, MilestonesState>(
      bloc: cubit,
      buildWhen: (a, b) => a.card != b.card,
      builder: (context, s) {
        final m = s.card;
        if (m == null) return const SizedBox.shrink();
        final ds = context.ds;
        final c = ds.colors;
        return Padding(
          padding: EdgeInsets.only(bottom: ds.space.x3),
          child: DsCard(
            key: ValueKey('milestone-${m.id.name}'),
            semanticLabel: '${MilestoneStrings.cardLabel}: ${MilestoneTexts.title(m.id)}',
            child: Row(
              children: [
                DsIcon(DsIcons.plant, color: c.primary),
                SizedBox(width: ds.space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(MilestoneTexts.title(m.id), style: ds.type.label),
                      Text(
                        MilestoneTexts.subtitle(m.id),
                        style: ds.type.caption.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                DsButton(
                  key: const ValueKey('milestone-ok'),
                  label: MilestoneStrings.ok,
                  variant: DsButtonVariant.ghost,
                  size: DsButtonSize.small,
                  onPressed: () => unawaited(cubit.dismiss()),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
