import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/program_calendar.dart';
import '../../../../core/utils/dates.dart';
import '../../domain/journey.dart';
import '../roadmap_state.dart';

/// The year as 12 stations (phases 1–3, months 4–12) on a vertical line,
/// with an amber «أنت هنا» on the current one. Amber = "now" (brand rule).
class JourneyTimeline extends StatelessWidget {
  const JourneyTimeline({super.key, required this.state});

  final RoadmapState state;

  @override
  Widget build(BuildContext context) {
    final stations = Journey.stations;
    final start = state.programStart;
    final calendar = start == null ? null : ProgramCalendar(start);
    return DsCard(
      title: RoadmapStrings.journeyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, s) in stations.indexed)
            _StationRow(
              key: ValueKey('station-${s.kind.name}-${s.number}'),
              station: s,
              timing: Journey.timingOf(i, state.week),
              isFirst: i == 0,
              isLast: i == stations.length - 1,
              week: state.week,
              started: state.started,
              dates: calendar == null
                  ? null
                  : WeekStrings.range(
                      calendar.startOfWeek(s.firstWeek),
                      Dates.addDays(calendar.startOfWeek(s.lastWeek), 6),
                    ),
              joining: s.kind == StationKind.phase && s.number > 1
                  ? [for (final a in Journey.startingAt(state.areas, s.number)) a.nameAr]
                  : const [],
            ),
        ],
      ),
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({
    super.key,
    required this.station,
    required this.timing,
    required this.isFirst,
    required this.isLast,
    required this.week,
    required this.started,
    required this.dates,
    required this.joining,
  });

  final JourneyStation station;
  final StationTiming timing;
  final bool isFirst;
  final bool isLast;
  final int week;
  final bool started;
  final String? dates;
  final List<String> joining;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final current = timing == StationTiming.current;
    final past = timing == StationTiming.past;
    final title = station.kind == StationKind.phase
        ? S.phase(station.number)
        : WeekStrings.monthN(station.number);
    final weeks = station.kind == StationKind.phase
        ? RoadmapStrings.weeksRange(station.firstWeek, station.lastWeek)
        : null;
    final where = current && started && week <= station.lastWeek
        ? RoadmapStrings.weekOfStation(week - station.firstWeek + 1, 4)
        : null;
    final caption = [?weeks, ?dates, ?where].join(' · ');
    final tag = current ? (started ? RoadmapStrings.youAreHere : RoadmapStrings.startsHere) : null;

    final nodeSize = current ? 18.0 : 12.0;
    final node = Container(
      width: nodeSize,
      height: nodeSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: current
            ? c.accent
            : past
            ? c.primary
            : c.surface,
        border: Border.all(
          color: current ? c.accentStroke : (past ? c.primary : c.outlineStrong),
          width: 2,
        ),
      ),
    );
    Widget line(bool visible) =>
        Expanded(child: Container(width: 2, color: visible ? c.line : null));

    return MergeSemantics(
      child: Semantics(
        selected: current,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 24, child: Column(children: [line(!isFirst), node, line(!isLast)])),
              SizedBox(width: ds.space.x3),
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: (current ? ds.type.title : ds.type.bodyL).copyWith(
                                color: timing == StationTiming.future ? c.inkMuted : c.ink,
                              ),
                            ),
                          ),
                          if (tag != null) ...[
                            SizedBox(width: ds.space.x2),
                            Container(
                              padding: EdgeInsetsDirectional.symmetric(
                                horizontal: ds.space.x2,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(ds.radii.pill),
                              ),
                              child: Text(tag, style: ds.type.caption),
                            ),
                          ],
                        ],
                      ),
                      if (caption.isNotEmpty)
                        Text(caption, style: ds.type.caption.copyWith(color: c.inkMuted)),
                      if (joining.isNotEmpty)
                        Text(
                          RoadmapStrings.joining(joining),
                          style: ds.type.caption.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
