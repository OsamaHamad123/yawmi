import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/stats_calculator.dart';

/// Prayers in the period: "٢٨ من ٣٥" + one bar per prayer. The schema
/// stores "prayed" (not "on time"), so the bars are logged / days.
/// All zero → one friendly line, never five 0% bars (UX §1.6).
class PrayersCard extends StatelessWidget {
  const PrayersCard({super.key, required this.summary});

  final StatsSummary summary;

  static const names = [
    StatsStrings.fajr,
    StatsStrings.dhuhr,
    StatsStrings.asr,
    StatsStrings.maghrib,
    StatsStrings.isha,
  ];

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final days = summary.days;
    final counts = [for (final p in summary.perPrayerPct) (p * days).round()];
    final done = counts.fold<int>(0, (a, b) => a + b);
    if (done == 0) {
      return DsCard(
        title: StatsStrings.prayers,
        child: Text(StatsStrings.prayersEmpty, style: ds.type.body.copyWith(color: c.inkMuted)),
      );
    }
    final total = days * 5;
    var weakest = 0;
    for (var i = 1; i < 5; i++) {
      if (counts[i] < counts[weakest]) weakest = i;
    }
    final insight = done == total
        ? StatsStrings.allPrayersFull
        : StatsStrings.weakest(names[weakest]);
    return DsCard(
      title: StatsStrings.prayers,
      trailing: Text(
        StatsStrings.percent(summary.prayersPct),
        style: ds.type.numeric(ds.type.title).copyWith(color: c.primary),
      ),
      semanticLabel: '${StatsStrings.prayers}: ${StatsStrings.prayedOf(done, total)}. $insight',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(StatsStrings.prayedOf(done, total), style: ds.type.bodyL),
          Text(insight, style: ds.type.caption.copyWith(color: c.inkMuted)),
          SizedBox(height: ds.space.x3),
          for (var i = 0; i < 5; i++)
            Padding(
              padding: EdgeInsets.only(bottom: ds.space.x2),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(names[i], style: ds.type.label),
                  ),
                  SizedBox(width: ds.space.x2),
                  Expanded(
                    child: DsProgressBar(
                      value: summary.perPrayerPct[i],
                      semanticLabel: names[i],
                      semanticValue: StatsStrings.prayedOf(counts[i], days),
                    ),
                  ),
                  SizedBox(width: ds.space.x2),
                  Text(
                    StatsStrings.prayedOf(counts[i], days),
                    style: ds.type.numeric(ds.type.caption).copyWith(color: c.inkMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
