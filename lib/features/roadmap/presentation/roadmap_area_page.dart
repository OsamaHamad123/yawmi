import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/program/area.dart';
import '../../../core/program/program_calendar.dart';
import '../domain/item_status.dart';
import '../domain/roadmap_item.dart';
import 'roadmap_cubit.dart';
import 'roadmap_state.dart';
import 'widgets/period_section.dart';
import 'widgets/plan_item_row.dart';

/// One area's plan: 12(+1)-week timeline, months 4–12, milestones.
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
          appBar: AppBar(title: Text(area?.nameAr ?? RoadmapStrings.title)),
          body: state.loading
              ? const DsLoading()
              : area == null
              ? const DsEmptyState(message: RoadmapStrings.areaNotFound)
              : _AreaPlan(area: area, state: state),
        );
      },
    ),
  );
}

enum _Tab { weeks, months, milestones }

class _AreaPlan extends StatefulWidget {
  const _AreaPlan({required this.area, required this.state});

  final Area area;
  final RoadmapState state;

  @override
  State<_AreaPlan> createState() => _AreaPlanState();
}

class _AreaPlanState extends State<_AreaPlan> {
  // After week 12 the months are "now", so open there.
  late _Tab _tab = ProgramCalendar.monthForWeek(widget.state.week) == null
      ? _Tab.weeks
      : _Tab.months;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final state = widget.state;
    final area = widget.area;
    final cubit = context.read<RoadmapCubit>();
    final active = state.isActive(area);
    final summary = state.summaries.firstWhere((s) => s.area.id == area.id);
    final currentMonth = ProgramCalendar.monthForWeek(state.week);

    Widget row(RoadmapItem item) => PlanItemRow(
      key: ValueKey(item.id),
      item: item,
      status: state.statusOf(item.id),
      // Not started yet: readable, not editable.
      onCycleStatus: active ? () => cubit.cycleStatus(item.id) : null,
      onJumpStatus: active ? () => cubit.jumpStatus(item.id) : null,
    );

    List<Widget> periods(
      Map<int, List<RoadmapItem>> byPeriod,
      int? current,
      String Function(int) label,
    ) => [
      for (final e in byPeriod.entries)
        PeriodSection(
          key: ValueKey('${_tab.name}-${e.key}'),
          label: label(e.key),
          areaId: area.id,
          timing: current == null
              ? PeriodTiming.future
              : e.key < current
              ? PeriodTiming.past
              : e.key == current
              ? PeriodTiming.current
              : PeriodTiming.future,
          done: e.value.where((i) => state.statusOf(i.id) == ItemStatus.done).length,
          total: e.value.length,
          children: [for (final i in e.value) row(i)],
        ),
    ];

    final content = switch (_tab) {
      _Tab.weeks => periods(
        state.byPeriod(area.id, RoadmapKind.week),
        currentMonth == null ? state.week : 99,
        S.week,
      ),
      _Tab.months => periods(
        state.byPeriod(area.id, RoadmapKind.month),
        currentMonth ?? 0,
        RoadmapStrings.month,
      ),
      _Tab.milestones => [
        if (state.itemsOf(area.id, RoadmapKind.milestone).isNotEmpty)
          DsCard(
            areaId: area.id,
            padding: EdgeInsetsDirectional.fromSTEB(
              ds.space.x4,
              ds.space.x2,
              ds.space.x2,
              ds.space.x2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final i in state.itemsOf(area.id, RoadmapKind.milestone)) row(i)],
            ),
          ),
      ],
    };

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
          _AreaHeader(summary: summary),
          if (!active) ...[
            SizedBox(height: ds.space.x3),
            DsCard(
              color: ds.colors.surface2,
              child: Text(
                RoadmapStrings.inactiveBanner(area.phaseStart, summary.startWeek),
                style: ds.type.body,
              ),
            ),
          ],
          SizedBox(height: ds.space.x4),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final (tab, label) in [
                (_Tab.weeks, RoadmapStrings.tabWeeks),
                (_Tab.months, RoadmapStrings.tabMonths),
                (_Tab.milestones, RoadmapStrings.tabMilestones),
              ])
                DsChip(
                  label: label,
                  selected: _tab == tab,
                  onSelected: (_) => setState(() => _tab = tab),
                ),
            ],
          ),
          SizedBox(height: ds.space.x3),
          if (content.isEmpty)
            const DsEmptyState(message: RoadmapStrings.emptySection, compact: true)
          else
            ...content,
        ],
      ),
    );
  }
}

class _AreaHeader extends StatelessWidget {
  const _AreaHeader({required this.summary});

  final AreaSummary summary;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = ds.colors.area(summary.area.id);
    return DsCard(
      areaId: summary.area.id,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${S.phase(summary.area.phaseStart)} · ${RoadmapStrings.planTotal(summary.done, summary.total)}',
            style: ds.type.label,
          ),
          if (summary.done > 0) ...[
            SizedBox(height: ds.space.x2),
            DsProgressBar(value: summary.ratio, color: color),
          ],
        ],
      ),
    );
  }
}
