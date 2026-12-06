import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../ai/presentation/claude_progress_cards.dart';
import '../../habits/presentation/widgets/custom_habits_stats_card.dart';
import '../../insights/presentation/insights_card.dart';
import '../../insights/presentation/insights_cubit.dart';
import '../../milestones/presentation/widgets/milestones_list_card.dart';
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

/// The three parts of the Progress tab. One long scroll of ten cards made
/// "how am I doing?" hard to answer; each segment is one question.
enum ProgressSegment {
  /// Insights, prayers, habits, sleep: "this week / month at a glance".
  summary,

  /// Strength, body trend, khatma: slow, physical progress.
  body,

  /// The year heatmap and milestones.
  year;

  String get label => switch (this) {
    summary => StatsStrings.segSummary,
    body => StatsStrings.segBody,
    year => StatsStrings.segYear,
  };

  /// The 7 / 30 day filter means nothing for the year view.
  bool get usesPeriod => this != year;
}

/// The body of one [ProgressSegment] (the Progress tab owns the header,
/// the segments and the period toggle). Needs a [StatsCubit] above it.
class StatsView extends StatelessWidget {
  const StatsView({super.key, this.segment = ProgressSegment.summary});

  final ProgressSegment segment;

  @override
  Widget build(BuildContext context) => BlocBuilder<StatsCubit, StatsState>(
    builder: (context, state) {
      final summary = state.summary;
      if (state.status == StatsStatus.loading || summary == null) {
        return const DsLoading();
      }
      const gap = DsGap(DsSpace.x3);
      const empty = DsCard(
        child: DsEmptyState(
          compact: true,
          icon: DsIconsDuotone.chartBar,
          message: StatsStrings.noData,
        ),
      );
      final children = switch (segment) {
        ProgressSegment.summary => [
          if (!summary.hasData)
            empty
          else ...[
            // I5: 1-3 sentences; guarded so tests without it build.
            // Claude: ask, plan suggestions, patterns (hidden without it).
            const ClaudeProgressCards(),
            if (sl.isRegistered<InsightsCubit>()) ...[const InsightsCard(), gap],
            PrayersCard(summary: summary),
            gap,
            HabitCards(summary: summary, gymThisWeek: state.gymThisWeek),
            gap,
            SleepChart(points: summary.sleep),
            // B12: self-contained, nothing until there's data.
            const CustomHabitsStatsCard(),
          ],
        ],
        ProgressSegment.body => [
          if (summary.hasData) StrengthCard(habits: state.habits) else empty,
          // G3: monthly body trend; hidden until the first reading.
          if (sl.isRegistered<WeeklyLogRepository>()) const BodyTrendCard(),
          if (KhatmaCard.isAvailable) ...[gap, const KhatmaCard()],
        ],
        ProgressSegment.year => [
          // M3 year heatmap, D2 milestones; guarded for tests.
          if (sl.isRegistered<YearHeatmapCubit>()) ...[const YearHeatmapCard(), gap],
          const MilestonesListCard(),
        ],
      };
      return DsScreenList(
        key: PageStorageKey(segment),
        onRefresh: context.read<StatsCubit>().load,
        children: children,
      );
    },
  );
}

/// Segments + the 7 / 30 toggle, pinned under the Progress header. Wraps
/// to two lines at large text instead of overflowing.
class ProgressControls extends StatelessWidget {
  const ProgressControls({super.key, required this.segment, required this.onSegment});

  final ProgressSegment segment;
  final ValueChanged<ProgressSegment> onSegment;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: ds.space.x4,
      runSpacing: ds.space.x2,
      children: [
        Semantics(
          label: StatsStrings.segmentsLabel,
          container: true,
          child: Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final s in ProgressSegment.values)
                DsChip(
                  key: ValueKey('progress-segment-${s.name}'),
                  label: s.label,
                  selected: s == segment,
                  onSelected: (_) => onSegment(s),
                ),
            ],
          ),
        ),
        if (segment.usesPeriod)
          BlocSelector<StatsCubit, StatsState, int>(
            selector: (s) => s.period,
            builder: (context, period) =>
                _PeriodToggle(period: period, onChanged: context.read<StatsCubit>().setPeriod),
          ),
      ],
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.period, required this.onChanged});

  final int period;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: StatsStrings.periodLabel,
    container: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DsChip(label: StatsStrings.days7, selected: period == 7, onSelected: (_) => onChanged(7)),
        const DsGap.h(DsSpace.x2),
        DsChip(
          label: StatsStrings.days30,
          selected: period == 30,
          onSelected: (_) => onChanged(30),
        ),
      ],
    ),
  );
}
