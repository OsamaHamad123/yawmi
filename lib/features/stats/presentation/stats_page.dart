import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../habits/presentation/widgets/custom_habits_stats_card.dart';
import '../../insights/presentation/insights_card.dart';
import '../../insights/presentation/insights_cubit.dart';
import '../../milestones/presentation/widgets/milestones_list_card.dart';
import '../../monthly_review/presentation/monthly_review_entry.dart';
import '../../quran/presentation/widgets/khatma_panel.dart';
import '../../weekly_log/domain/weekly_log_repository.dart';
import '../../weekly_log/presentation/body_trend_card.dart';
import '../../year_heatmap/presentation/year_heatmap_card.dart';
import '../../year_heatmap/presentation/year_heatmap_cubit.dart';
import 'stats_cubit.dart';
import 'stats_state.dart';
import 'widgets/habit_cards.dart';
import 'widgets/prayers_card.dart';
import 'widgets/sleep_chart.dart';
import 'widgets/strength_card.dart';

/// Stats v2. Embedded in the Progress tab (which owns the AppBar), so this
/// page has no AppBar of its own: a section title + a quiet 7/30 filter.
class StatsPage extends StatelessWidget {
  const StatsPage({super.key, this.header});

  /// Scrolls with the stats, above them (the Progress tab's plan card).
  final Widget? header;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<StatsCubit>()..load(),
    child: StatsView(header: header),
  );
}

class StatsView extends StatelessWidget {
  const StatsView({super.key, this.header});

  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Scaffold(
      body: BlocBuilder<StatsCubit, StatsState>(
        builder: (context, state) {
          final summary = state.summary;
          if (state.status == StatsStatus.loading || summary == null) {
            return const DsLoading();
          }
          final cubit = context.read<StatsCubit>();
          final gap = SizedBox(height: ds.space.x3);
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.screen,
                ds.space.x2,
                ds.space.screen,
                ds.space.x12 * 2,
              ),
              children: [
                ?header,
                DsSectionTitle(
                  StatsStrings.title,
                  trailing: _PeriodToggle(period: state.period, onChanged: cubit.setPeriod),
                ),
                gap,
                if (!summary.hasData)
                  const DsCard(
                    child: DsEmptyState(
                      compact: true,
                      icon: DsIconsDuotone.chartBar,
                      message: StatsStrings.noData,
                    ),
                  )
                else ...[
                  // I5: 1-3 sentences; guarded so Stats tests without it build.
                  if (sl.isRegistered<InsightsCubit>()) ...[const InsightsCard(), gap],
                  PrayersCard(summary: summary),
                  gap,
                  HabitCards(summary: summary, gymThisWeek: state.gymThisWeek),
                  gap,
                  SleepChart(points: summary.sleep),
                  gap,
                  StrengthCard(habits: state.habits),
                  // B12 / D2: self-contained, nothing until there's data.
                  const CustomHabitsStatsCard(),
                  const MilestonesListCard(),
                ],
                if (KhatmaCard.isAvailable) ...[gap, const KhatmaCard()],
                // G3: monthly body trend; hidden until the first reading.
                // Guarded so Stats tests without the feature still build.
                if (sl.isRegistered<WeeklyLogRepository>()) const BodyTrendCard(),
                // M3 year heatmap + I4 monthly review (WS-X), guarded too.
                if (sl.isRegistered<YearHeatmapCubit>()) ...[gap, const YearHeatmapCard()],
                const MonthlyReviewEntry(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.period, required this.onChanged});

  final int period;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      label: StatsStrings.periodLabel,
      container: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DsChip(label: StatsStrings.days7, selected: period == 7, onSelected: (_) => onChanged(7)),
          SizedBox(width: ds.space.x2),
          DsChip(
            label: StatsStrings.days30,
            selected: period == 30,
            onSelected: (_) => onChanged(30),
          ),
        ],
      ),
    );
  }
}
