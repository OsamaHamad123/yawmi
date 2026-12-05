import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../domain/area_counter_config.dart';
import '../domain/weekly_log_models.dart';
import 'weekly_log_cubit.dart';

/// Two rows at the bottom of Week: the wins archive (K5) and the area
/// counters history (K1). Full-screen pages on the root navigator, like
/// the check-in (no GoRoute: the router belongs to the shell workstream).
class WeeklyLogLinks extends StatelessWidget {
  const WeeklyLogLinks({super.key});

  static Future<void> _push(BuildContext context, Widget page) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final chevron = DsIcon(DsIcons.caretRight, color: ds.colors.inkMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsListRow(
          title: WeeklyLogStrings.winsArchive,
          leadingIcon: DsIcons.star,
          trailing: chevron,
          onTap: () => _push(context, const WinsArchivePage()),
        ),
        DsListRow(
          title: WeeklyLogStrings.countersHistory,
          leadingIcon: DsIcons.chartBar,
          trailing: chevron,
          onTap: () => _push(context, const CountersHistoryPage()),
        ),
      ],
    );
  }
}

class _WeeklyLogScaffold extends StatelessWidget {
  const _WeeklyLogScaffold({required this.title, required this.cubit, required this.body});

  final String title;
  final WeeklyLogCubit? cubit;
  final Widget Function(BuildContext, WeeklyLogState) body;

  @override
  Widget build(BuildContext context) => BlocProvider<WeeklyLogCubit>(
    create: (_) => (cubit ?? sl<WeeklyLogCubit>())..load(),
    child: Scaffold(
      appBar: AppBar(title: Text(title)),
      body: BlocBuilder<WeeklyLogCubit, WeeklyLogState>(builder: body),
    ),
  );
}

/// K5: every week's wins, newest first.
class WinsArchivePage extends StatelessWidget {
  const WinsArchivePage({super.key, this.cubit});

  /// Injectable for widget tests.
  final WeeklyLogCubit? cubit;

  @override
  Widget build(BuildContext context) => _WeeklyLogScaffold(
    title: WeeklyLogStrings.winsArchive,
    cubit: cubit,
    body: (context, state) {
      if (state.loading && state.wins.isEmpty) return const DsLoading();
      if (state.wins.isEmpty) {
        return const DsEmptyState(icon: DsIconsDuotone.sparkle, message: WeeklyLogStrings.noWins);
      }
      final ds = context.ds;
      return ListView(
        padding: EdgeInsetsDirectional.all(ds.space.screen),
        children: [
          Text(
            WeeklyLogStrings.winsCount(state.winCount),
            style: ds.type.body.copyWith(color: ds.colors.inkMuted),
          ),
          for (final w in state.wins) ...[
            SizedBox(height: ds.space.x4),
            DsSectionTitle(_weekTitle(w.week, w.weekStart)),
            SizedBox(height: ds.space.x2),
            DsCard(
              padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
              child: Column(
                children: [
                  for (final win in w.wins) DsListRow(title: win.text, leadingIcon: DsIcons.star),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// K1: per area, the weekly numbers of past check-ins, newest first.
class CountersHistoryPage extends StatelessWidget {
  const CountersHistoryPage({super.key, this.cubit});

  final WeeklyLogCubit? cubit;

  @override
  Widget build(BuildContext context) => _WeeklyLogScaffold(
    title: WeeklyLogStrings.countersHistory,
    cubit: cubit,
    body: (context, state) {
      if (state.loading && state.counters.isEmpty) return const DsLoading();
      if (state.counters.isEmpty) {
        return const DsEmptyState(
          icon: DsIconsDuotone.chartBar,
          message: WeeklyLogStrings.noCounters,
        );
      }
      final ds = context.ds;
      final start = state.programStart;
      return ListView(
        padding: EdgeInsetsDirectional.all(ds.space.screen),
        children: [
          for (final h in state.counters) ...[
            DsCard(
              title: h.area.nameAr,
              areaId: h.area.id,
              padding: EdgeInsetsDirectional.only(top: ds.space.x4, bottom: ds.space.x2),
              child: Column(
                children: [
                  for (final e in h.entries)
                    DsListRow(
                      title: _weekTitle(
                        start == null ? 0 : ProgramCalendar(start).week(e.weekStart),
                        e.weekStart,
                      ),
                      subtitle: countersLine(e),
                    ),
                ],
              ),
            ),
            SizedBox(height: ds.space.x3),
          ],
        ],
      );
    },
  );
}

String _weekTitle(int week, DateTime weekStart) {
  final range = WeekStrings.range(weekStart, Dates.addDays(weekStart, 6));
  return week < 1 ? range : '${WeeklyLogStrings.weekN(week)} · $range';
}

/// "عروض اتبعتت ٣ · ردود ١" (config order), then the note on its own line.
String countersLine(AreaCounterEntry e) {
  final parts = [
    for (final c in AreaCounters.of(e.areaId))
      if (e.counts[c.key] != null) '${c.label} ${arNum(e.counts[c.key]!)}',
  ];
  final note = e.note?.trim() ?? '';
  return [if (parts.isNotEmpty) parts.join(' · '), if (note.isNotEmpty) '«$note»'].join('\n');
}
