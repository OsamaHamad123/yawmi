import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/roadmap_item.dart';
import 'roadmap_cubit.dart';
import 'roadmap_state.dart';
import 'widgets/period_group.dart';
import 'widgets/roadmap_item_card.dart';

/// One area's full plan: weeks 1–13 timeline, months 4–12, milestones.
class RoadmapAreaPage extends StatelessWidget {
  const RoadmapAreaPage({super.key, required this.areaId});

  final String areaId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RoadmapCubit>()..load(),
    child: BlocBuilder<RoadmapCubit, RoadmapState>(
      builder: (context, state) {
        final area = state.area(areaId);
        return Scaffold(
          appBar: AppBar(
            title: Text(area?.nameAr ?? RoadmapStrings.title),
            bottom: area == null
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(4),
                    child: Container(height: 4, color: AppColors.fromHex(area.color)),
                  ),
          ),
          body: state.loading
              ? const LoadingView()
              : area == null
              ? const EmptyView(message: RoadmapStrings.areaNotFound)
              : _AreaPlan(areaId: areaId, state: state),
        );
      },
    ),
  );
}

class _AreaPlan extends StatelessWidget {
  const _AreaPlan({required this.areaId, required this.state});

  final String areaId;
  final RoadmapState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoadmapCubit>();
    final weeks = state.byPeriod(areaId, RoadmapKind.week);
    final months = state.byPeriod(areaId, RoadmapKind.month);
    final milestones = state.itemsOf(areaId, RoadmapKind.milestone);
    final currentMonth = ProgramCalendar.monthForWeek(state.week);

    Widget card(RoadmapItem item, {bool highlighted = false}) => RoadmapItemCard(
      key: ValueKey(item.id),
      item: item,
      status: state.statusOf(item.id),
      highlighted: highlighted,
      onCycleStatus: () => cubit.cycleStatus(item.id),
    );

    if (weeks.isEmpty && months.isEmpty && milestones.isEmpty) {
      return RefreshIndicator(
        onRefresh: cubit.load,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(message: RoadmapStrings.emptyArea),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (weeks.isNotEmpty) ...[
            const _SectionTitle(RoadmapStrings.weeksSection),
            for (final e in weeks.entries)
              PeriodGroup(
                label: S.week(e.key),
                current: e.key == state.week,
                children: [for (final i in e.value) card(i, highlighted: e.key == state.week)],
              ),
          ],
          if (months.isNotEmpty) ...[
            const _SectionTitle(RoadmapStrings.monthsSection),
            for (final e in months.entries)
              PeriodGroup(
                label: RoadmapStrings.month(e.key),
                current: e.key == currentMonth,
                children: [for (final i in e.value) card(i, highlighted: e.key == currentMonth)],
              ),
          ],
          if (milestones.isNotEmpty) ...[
            const _SectionTitle(RoadmapStrings.milestonesSection),
            for (final i in milestones) card(i),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}
