import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';
import '../../domain/week_plan.dart';

/// "الأسبوع ٣" + "المرحلة ١ · ٢٠–٢٦ ديسمبر" + the "٣ من ٩" ring. After
/// week 12 the headline is "الشهر ٤": the items are the month's (H5).
/// Before the program starts it reads as a calm preview, not a warning.
class WeekHeader extends StatelessWidget {
  const WeekHeader({super.key, required this.position, required this.done, required this.total});

  final WeekPosition position;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final started = position.hasStarted;
    final month = position.month;
    final end = Dates.addDays(position.weekStart, 6);
    return DsCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    !started
                        ? WeekStrings.previewWeek(position.week)
                        : month != null
                        ? WeekStrings.monthN(month)
                        : WeekStrings.weekN(position.week),
                    style: ds.type.headline,
                  ),
                ),
                SizedBox(height: ds.space.x1),
                Text(
                  // After week 12 the headline is the month, so the week
                  // number moves down here: "الأسبوع ١٣ · المرحلة ٣ · …".
                  [
                    if (month != null) WeekStrings.weekN(position.week),
                    WeekStrings.phaseN(position.phase),
                    WeekStrings.range(position.weekStart, end),
                  ].join(' · '),
                  style: ds.type.caption.copyWith(color: c.inkMuted),
                ),
                if (month != null) ...[
                  SizedBox(height: ds.space.x1),
                  Text(WeekStrings.monthlyNote, style: ds.type.label),
                ],
                if (!started) ...[
                  SizedBox(height: ds.space.x3),
                  Container(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: ds.space.x3,
                      vertical: ds.space.x1,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface2,
                      borderRadius: BorderRadius.circular(ds.radii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DsIcon(DsIcons.calendarBlank, size: 16, color: c.inkMuted),
                        SizedBox(width: ds.space.x1),
                        Flexible(
                          child: Text(
                            WeekStrings.startsOn(position.programStart),
                            style: ds.type.label,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ds.space.x2),
                  Text(WeekStrings.previewNote, style: ds.type.body.copyWith(color: c.inkMuted)),
                ],
              ],
            ),
          ),
          if (started && total > 0) ...[
            SizedBox(width: ds.space.x3),
            DsProgressRing(
              value: done / total,
              size: 76,
              semanticLabel: WeekStrings.doneOfLabel(done, total),
              semanticValue: WeekStrings.doneOf(done, total),
              // Scales down instead of wrapping at large text sizes.
              child: Padding(
                padding: EdgeInsetsDirectional.all(ds.space.x3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    WeekStrings.doneOf(done, total),
                    style: ds.type.numeric(ds.type.label),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
