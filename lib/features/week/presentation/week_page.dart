import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../../core/storage/local_store.dart';
import '../../money/domain/money_repository.dart';
import '../../money/presentation/widgets/income_goal_card.dart';
import '../../monthly_review/presentation/monthly_review_entry.dart';
import '../../stats/domain/stats_repository.dart';
import '../../today/presentation/sheets/make_main_task_sheet.dart';
import '../../today/presentation/today_cubit.dart';
import '../../weekly_log/presentation/weekly_log_pages.dart';
import '../domain/item_metrics.dart';
import 'checkin/checkin_page.dart';
import 'week_cubit.dart';
import 'week_state.dart';
import 'widgets/area_items_group.dart';
import 'widgets/ask_claude_card.dart';
import 'widgets/checkin_card.dart';
import 'widgets/free_tasks_section.dart';
import 'widgets/review_card.dart';
import 'widgets/week_focus_card.dart';
import 'widgets/week_header.dart';
import 'widgets/week_numbers_card.dart';

class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<WeekCubit>()..load(),
    child: DsScreen(
      title: WeekStrings.title,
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
    const gap = DsGap(DsSpace.x4);
    final chevron = DsIcon(DsIcons.caretRight, color: ds.colors.inkMuted);
    final checkinLater = started && !state.checkinWindowOpen && state.review == null;

    return DsScreenList(
      onRefresh: cubit.load,
      children: [
        WeekHeader(position: position, done: state.doneCount, total: state.totalCount),
        // Income is the plan's first priority: in sight next to the week.
        if (sl.isRegistered<MoneyRepository>() && sl.isRegistered<LocalStore>()) ...[
          gap,
          IncomeGoalCard(money: sl(), store: sl()),
        ],
        // Plan v3's three Friday numbers, live all week.
        if (started &&
            sl.isRegistered<MoneyRepository>() &&
            sl.isRegistered<StatsRepository>()) ...[
          gap,
          WeekNumbersCard(money: sl(), days: sl(), weekStart: position.weekStart),
        ],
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
        // Thursday evening → Saturday: the screen's one primary action.
        if (state.showCheckinCard) ...[gap, CheckinCard(onStart: () => _openCheckin(context))],
        if (state.review != null) ...[gap, ReviewCard(review: state.review!)],
        if (state.aiReview.visible) ...[
          gap,
          AskClaudeCard(status: state.aiReview, onAsk: cubit.requestAiReview),
        ],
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
            onMakeMainTask: sl.isRegistered<TodayCubit>()
                ? (title) => showMakeMainTaskSheet(
                    context,
                    task: title,
                    // Through Today's cubit: the normal cache + sync path,
                    // and Today shows it at once.
                    setMainTask: (t, day) => sl<TodayCubit>().setMainTask(t, on: day),
                  )
                : null,
          ),
        ],
        const DsGap(DsSpace.x2),
        // The whole plan is pushed on top of Week (back returns here).
        DsListRow(
          key: const ValueKey('week-plan-row'),
          title: RoadmapStrings.fullPlan,
          subtitle: state.inactiveCount > 0
              ? WeekStrings.laterAreas(state.inactiveCount)
              : WeekStrings.planRowHint,
          leadingIcon: DsIcons.flag,
          trailing: chevron,
          onTap: () => context.push(Routes.roadmap),
        ),
        const DsGap(DsSpace.x6),
        FreeTasksSection(state: state),
        // One home for every look back: check-in (early), the monthly
        // review, and past check-ins (K1 / K5).
        const DsGap(DsSpace.x6),
        const DsSectionTitle(WeekStrings.reviewsSection),
        const DsGap(DsSpace.x2),
        if (checkinLater) ...[
          CheckinCard(early: true, onStart: () => _openCheckin(context)),
          const DsGap(DsSpace.x2),
        ],
        // I4 (renders nothing if not registered; says when it is due).
        const MonthlyReviewEntry(),
        const WeeklyLogLinks(),
      ],
    );
  }
}
