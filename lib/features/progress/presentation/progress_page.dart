import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../../core/router/shell/sync_indicator.dart';
import '../../roadmap/presentation/roadmap_cubit.dart';
import '../../roadmap/presentation/roadmap_state.dart';
import '../../roadmap/presentation/widgets/plan_snapshot_card.dart';
import '../../stats/presentation/stats_page.dart';

/// "التقدّم" tab: "how am I doing?" = stats + the plan.
///
/// Top: a compact plan snapshot (WS-F) — active areas with this week's
/// progress, later areas as one line — that opens the Roadmap. Below: the
/// [StatsPage] embedded as-is (owned by the Money/Stats workstream).
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.stats = const StatsPage(), this.roadmapCubit});

  /// Injectable so widget tests don't need the stats feature's DI.
  final Widget stats;

  /// Injectable for tests; defaults to `sl<RoadmapCubit>()`.
  final RoadmapCubit Function()? roadmapCubit;

  @override
  Widget build(BuildContext context) {
    final createCubit =
        roadmapCubit ?? (sl.isRegistered<RoadmapCubit>() ? sl.get<RoadmapCubit> : null);
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.navProgress),
        actions: [
          if (sl.isRegistered<SyncStatusWatcher>()) SyncIndicator(watcher: sl()),
          DsIconButton(
            icon: DsIcons.gear,
            semanticLabel: S.settings,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: Column(
        children: [
          if (createCubit != null)
            BlocProvider<RoadmapCubit>(
              create: (_) => createCubit()..load(),
              child: const _PlanSnapshot(),
            ),
          Expanded(
            // The outer AppBar already handled the status-bar inset.
            child: MediaQuery.removePadding(context: context, removeTop: true, child: stats),
          ),
        ],
      ),
    );
  }
}

class _PlanSnapshot extends StatelessWidget {
  const _PlanSnapshot();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<RoadmapCubit, RoadmapState>(
      builder: (context, state) {
        // No spinner up here: the stats below are the main content, and
        // the cache paints this card on the next frame anyway.
        if (state.loading || state.areas.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space.screen,
            ds.space.x1,
            ds.space.screen,
            ds.space.x2,
          ),
          child: PlanSnapshotCard(state: state, onOpen: () => context.go(Routes.roadmap)),
        );
      },
    );
  }
}
