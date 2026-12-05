import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../domain/prayer_status.dart';
import 'today_format.dart';

/// The five pills (Fajr at the start = right in Arabic) + "all five" line.
/// Tap = log / unlog (on time vs late decided by the clock); long-press =
/// the prayer sheet (mark late / on time / undo).
class TodayPrayerStrip extends StatelessWidget {
  const TodayPrayerStrip({
    super.key,
    required this.times,
    required this.statuses,
    required this.onTap,
    required this.onLongPress,
  });

  final DayPrayerTimes times;
  final Map<Prayer, PrayerStatus> statuses;
  final ValueChanged<Prayer> onTap;
  final ValueChanged<Prayer> onLongPress;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final allDone = Prayer.values.every((p) => statuses[p]?.isDone ?? false);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsPrayerStrip(
          items: [
            for (final p in Prayer.values)
              DsPrayerItem(
                name: TodayFormat.prayer(p),
                time: TodayFormat.shortTime(times[p]),
                semanticTime: TodayFormat.spokenTime(times[p]),
                state: TodayFormat.prayerState(statuses[p] ?? PrayerStatus.upcoming),
              ),
          ],
          onTap: (i) => onTap(Prayer.values[i]),
          onLongPress: (i) => onLongPress(Prayer.values[i]),
        ),
        if (allDone)
          Padding(
            padding: EdgeInsets.only(top: ds.space.x2),
            child: Text(
              TodayStrings.allPrayersDone,
              textAlign: TextAlign.center,
              style: ds.type.label.copyWith(color: ds.colors.primary),
            ),
          ),
      ],
    );
  }
}
