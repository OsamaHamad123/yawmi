import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../monthly_review/presentation/monthly_review_entry.dart';
import '../../weekly_log/presentation/weekly_log_pages.dart';
import '../domain/item_metrics.dart';
import 'checkin/checkin_page.dart';
import 'week_cubit.dart';
import 'week_state.dart';
import 'widgets/area_items_group.dart';
import 'widgets/checkin_card.dart';
import 'widgets/free_tasks_section.dart';
import 'widgets/review_card.dart';
import 'widgets/week_focus_card.dart';
import 'widgets/week_header.dart';

class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<WeekCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text(WeekStrings.title)),
      body: BlocBuilder<WeekCubit, WeekState>(builder: (context, state) => _WeekBody(state: state)),
    ),
  );
}

class _WeekBody extends StatelessWidget {
  const _WeekBody({required this.state});

  final WeekState state;

  /// The check-in is a full-screen flow pushed on the root navigator (no
  /// GoRoute: the router belongs to the shell workstream). The week is
  /// reloaded afterwards so the new review shows right away.
  Future<void> _openCheckin(BuildContext context) async {
    final cubit = context.read<WeekCubit>();
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const CheckinPage()));
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final position = state.position;
    if (state.loading || position == null) return const DsLoading();
    final ds = context.ds;
    final cubit = context.read<WeekCubit>();
    final started = position.hasStarted;
    // Before the start everything would read "٠ من ٣٥": no metrics, and
    // the status can't be changed yet (it is a preview).
    final metrics = started ? state.metrics : const <String, ItemMetric>{};
    final gap = SizedBox(height: ds.space.x4);

    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space.screen,
          ds.space.x2,
          ds.space.screen,
          ds.space.x8,
        ),
        children: [
          WeekHeader(position: position, done: state.doneCount, total: state.totalCount),
          // H1: last Friday's picks (H6) come first.
          if (state.focus.isNotEmpty) ...[
            gap,
            WeekFocusCard(
              items: state.focus,
              statusOf: state.statusOf,
              metrics: metrics,
              onCycleStatus: started ? cubit.cycleStatus : null,
              onJumpStatus: started ? cubit.jumpStatus : null,
            ),
          ],
          if (state.showCheckinCard) ...[gap, CheckinCard(onStart: () => _openCheckin(context))],
          // I4: last Friday of the month until the review is saved.
          const MonthlyReviewEntry(promptOnly: true),
          if (state.review != null) ...[gap, ReviewCard(review: state.review!)],
          if (started && state.allDone) ...[
            gap,
            Text(WeekStrings.allDone, style: ds.type.body.copyWith(color: ds.colors.success)),
          ],
          if (state.groups.isEmpty) ...[
            gap,
            const DsEmptyState(message: WeekStrings.noItems, compact: true),
          ],
          for (final g in state.groups) ...[
            gap,
            AreaItemsGroup(
              key: ValueKey(g.area.id),
              group: g,
              done: state.doneIn(g),
              statusOf: state.statusOf,
              metrics: metrics,
              onCycleStatus: started ? cubit.cycleStatus : null,
              onJumpStatus: started ? cubit.jumpStatus : null,
            ),
          ],
          if (state.inactiveCount > 0) ...[
            SizedBox(height: ds.space.x2),
            DsListRow(
              title: WeekStrings.laterAreas(state.inactiveCount),
              leadingIcon: DsIcons.hourglass,
              leadingColor: ds.colors.inkMuted,
              trailing: DsIcon(DsIcons.caretRight, color: ds.colors.inkMuted),
              onTap: () => context.go(Routes.roadmap),
            ),
          ],
          SizedBox(height: ds.space.x6),
          FreeTasksSection(state: state),
          // K1 / K5: past check-ins (wins archive, area numbers).
          SizedBox(height: ds.space.x6),
          const WeeklyLogLinks(),
          // I4: the monthly review (renders nothing if not registered).
          const MonthlyReviewEntry(),
        ],
      ),
    );
  }
}
