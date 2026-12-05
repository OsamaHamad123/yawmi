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
/// stats. The snapshot is passed into the stats list as its first child so
/// the whole tab scrolls as one page (a fixed card above the list ate half
/// the screen).
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.statsBuilder = _defaultStats, this.roadmapCubit});

  static Widget _defaultStats(Widget header) => StatsPage(header: header);

  /// Builds the scrolling stats list with [header] on top. Injectable so
  /// widget tests don't need the stats feature's DI.
  final Widget Function(Widget header) statsBuilder;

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
      // The outer AppBar already handled the status-bar inset.
      body: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: statsBuilder(
          createCubit == null
              ? const SizedBox.shrink()
              : BlocProvider<RoadmapCubit>(
                  create: (_) => createCubit()..load(),
                  child: const _PlanSnapshot(),
                ),
        ),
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
        // The stats list already pads the sides.
        return Padding(
          padding: EdgeInsets.only(bottom: ds.space.x4),
          child: PlanSnapshotCard(state: state, onOpen: () => context.go(Routes.roadmap)),
        );
      },
    );
  }
}
