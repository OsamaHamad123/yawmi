import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/program_calendar.dart';
import '../../domain/journey.dart';
import '../roadmap_state.dart';

/// "الأسبوع ٢ · المرحلة ١" (or "الشهر ٤ · الأسبوع ١٣") + a thin bar of how
/// far through the year we are. Before the start: a calm preview.
class JourneyHeader extends StatelessWidget {
  const JourneyHeader({super.key, required this.state});

  final RoadmapState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final month = ProgramCalendar.monthForWeek(state.week);
    final start = state.programStart;
    final String headline;
    final String caption;
    if (!state.started) {
      headline = RoadmapStrings.previewTitle;
      caption = start == null ? S.beforeStart : WeekStrings.startsOn(start);
    } else if (month != null) {
      headline = WeekStrings.monthN(month);
      caption = '${S.week(state.week)} · ${S.phase(state.phase)}';
    } else {
      headline = S.week(state.week);
      caption = S.phase(state.phase);
    }
    return DsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(headline, style: ds.type.headline)),
          SizedBox(height: ds.space.x1),
          Text(caption, style: ds.type.caption.copyWith(color: c.inkMuted)),
          if (!state.started) ...[
            SizedBox(height: ds.space.x2),
            Text(RoadmapStrings.previewNote, style: ds.type.body.copyWith(color: c.inkMuted)),
          ] else ...[
            SizedBox(height: ds.space.x3),
            DsProgressBar(
              value: Journey.progress(state.week),
              height: 6,
              semanticLabel: RoadmapStrings.journeyTitle,
              semanticValue: RoadmapStrings.journeyProgress(state.week),
            ),
          ],
        ],
      ),
    );
  }
}
