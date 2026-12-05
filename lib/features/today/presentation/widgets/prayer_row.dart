import 'package:flutter/material.dart';

import '../../../../core/models/day_log.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import 'prayer_button.dart';

/// The five prayers in order (Fajr on the right in RTL).
class PrayerRow extends StatelessWidget {
  const PrayerRow({
    super.key,
    required this.day,
    required this.times,
    required this.next,
    required this.onToggle,
  });

  final DayLog day;
  final DayPrayerTimes? times;
  final Prayer? next;
  final ValueChanged<Prayer> onToggle;

  bool _done(Prayer p) => switch (p) {
        Prayer.fajr => day.fajr,
        Prayer.dhuhr => day.dhuhr,
        Prayer.asr => day.asr,
        Prayer.maghrib => day.maghrib,
        Prayer.isha => day.isha,
      };

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final p in Prayer.values) ...[
            if (p != Prayer.fajr) const SizedBox(width: 6),
            Expanded(
              child: PrayerButton(
                prayer: p,
                time: times?.times[p],
                done: _done(p),
                isNext: next == p,
                onTap: () => onToggle(p),
              ),
            ),
          ],
        ],
      );
}
