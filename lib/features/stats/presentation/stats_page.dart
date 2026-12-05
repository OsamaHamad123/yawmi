import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/stats_calculator.dart';
import 'stats_cubit.dart';
import 'stats_state.dart';
import 'widgets/prayers_card.dart';
import 'widgets/sleep_chart.dart';
import 'widgets/stat_tile.dart';
import 'widgets/streaks_card.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<StatsCubit>()..load(),
        child: const _StatsView(),
      );
}

class _StatsView extends StatelessWidget {
  const _StatsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StatsStrings.title)),
      body: BlocBuilder<StatsCubit, StatsState>(
        builder: (context, state) {
          final summary = state.summary;
          final streaks = state.streaks;
          if (state.status == StatsStatus.loading || summary == null || streaks == null) {
            return const LoadingView();
          }
          final cubit = context.read<StatsCubit>();
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 7, label: Text(StatsStrings.days7)),
                    ButtonSegment(value: 30, label: Text(StatsStrings.days30)),
                  ],
                  selected: {state.period},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => cubit.setPeriod(s.first),
                ),
                const SizedBox(height: 12),
                if (!summary.hasData)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: EmptyView(
                      message: StatsStrings.noData,
                      icon: Icons.insights_rounded,
                    ),
                  )
                else ...[
                  PrayersCard(summary: summary),
                  const SizedBox(height: 8),
                  _Tiles(summary: summary),
                  const SizedBox(height: 8),
                  SleepChart(points: summary.sleep),
                  const SizedBox(height: 8),
                  StreaksCard(streaks: streaks),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.summary});

  final StatsSummary summary;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      StatTile(
        icon: Icons.menu_book_rounded,
        label: StatsStrings.quran,
        value: StatsStrings.pages(summary.quranTotal),
        caption: StatsStrings.quranAvg(summary.quranAvg.toStringAsFixed(1)),
      ),
      StatTile(
        icon: Icons.fitness_center_rounded,
        label: StatsStrings.gym,
        value: StatsStrings.times(summary.gymCount),
      ),
      StatTile(
        icon: Icons.center_focus_strong_rounded,
        label: StatsStrings.focus,
        value: arNum(summary.focusTotal),
      ),
      StatTile(
        icon: Icons.translate_rounded,
        label: StatsStrings.english,
        value: StatsStrings.minutes(summary.englishTotal),
      ),
    ];
    // Two per row; IntrinsicHeight keeps paired tiles the same height.
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[i]),
                Expanded(child: tiles[i + 1]),
              ],
            ),
          ),
      ],
    );
  }
}
