import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/stats_calculator.dart';

/// Overall prayer % plus one small bar per prayer.
class PrayersCard extends StatelessWidget {
  const PrayersCard({super.key, required this.summary});

  final StatsSummary summary;

  static const _names = [
    StatsStrings.fajr,
    StatsStrings.dhuhr,
    StatsStrings.asr,
    StatsStrings.maghrib,
    StatsStrings.isha,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: StatsStrings.prayers,
      trailing: Text(
        arNum('${(summary.prayersPct * 100).round()}%'),
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.primary,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    Text(arNum('${(summary.perPrayerPct[i] * 100).round()}%'),
                        style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 60,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: summary.perPrayerPct[i].clamp(0.04, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_names[i], style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
