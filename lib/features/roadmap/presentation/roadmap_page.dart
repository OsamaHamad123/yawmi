import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/state_views.dart';
import 'roadmap_cubit.dart';
import 'roadmap_state.dart';
import 'widgets/area_summary_tile.dart';

class RoadmapPage extends StatelessWidget {
  const RoadmapPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RoadmapCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text(RoadmapStrings.title)),
      body: BlocBuilder<RoadmapCubit, RoadmapState>(
        builder: (context, state) {
          if (state.loading) return const LoadingView();
          final cubit = context.read<RoadmapCubit>();
          if (state.areas.isEmpty) {
            return RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                children: const [
                  SizedBox(height: 120),
                  EmptyView(message: RoadmapStrings.emptyPlan),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                for (final s in state.summaries)
                  AreaSummaryTile(
                    summary: s,
                    onTap: () => context.go(Routes.roadmapArea(s.area.id)),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
