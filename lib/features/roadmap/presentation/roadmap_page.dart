import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import 'roadmap_cubit.dart';
import 'roadmap_state.dart';
import 'widgets/journey_header.dart';
import 'widgets/journey_timeline.dart';
import 'widgets/later_phases.dart';
import 'widgets/next_steps_card.dart';

/// The Journey (H4): where am I in the year, what is next per active area,
/// and the 12 stations. Replaces the old "10 cards at 0%" list; the area
/// detail stays one tap away from every area row.
class RoadmapPage extends StatelessWidget {
  const RoadmapPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RoadmapCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text(RoadmapStrings.title)),
      body: BlocBuilder<RoadmapCubit, RoadmapState>(
        builder: (context, state) {
          if (state.loading) return const DsLoading();
          final ds = context.ds;
          final cubit = context.read<RoadmapCubit>();
          void openArea(String id) => context.go(Routes.roadmapArea(id));
          final gap = SizedBox(height: ds.space.x4);
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.screen,
                ds.space.x2,
                ds.space.screen,
                ds.space.x6,
              ),
              children: [
                if (state.areas.isEmpty)
                  const DsEmptyState(message: RoadmapStrings.emptyPlan)
                else ...[
                  JourneyHeader(state: state),
                  gap,
                  NextStepsCard(state: state, onOpenArea: openArea),
                  if (state.areas.any((a) => !state.isActive(a))) ...[
                    SizedBox(height: ds.space.x3),
                    LaterPhases(state: state, onOpenArea: openArea),
                  ],
                  gap,
                  JourneyTimeline(state: state),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
