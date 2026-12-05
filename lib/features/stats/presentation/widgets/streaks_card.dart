import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/stats_calculator.dart';

class StreaksCard extends StatelessWidget {
  const StreaksCard({super.key, required this.streaks});

  final Streaks streaks;

  @override
  Widget build(BuildContext context) => SectionCard(
        title: StatsStrings.streaks,
        child: Row(
          children: [
            _Streak(
              icon: Icons.mosque_rounded,
              value: StatsStrings.daysCount(streaks.allPrayers),
              label: StatsStrings.prayerStreak,
            ),
            _Streak(
              icon: Icons.menu_book_rounded,
              value: StatsStrings.daysCount(streaks.quran),
              label: StatsStrings.quranStreak,
            ),
            _Streak(
              icon: Icons.fitness_center_rounded,
              value: StatsStrings.times(streaks.gymThisWeek),
              label: StatsStrings.gymThisWeek,
            ),
          ],
        ),
      );
}

class _Streak extends StatelessWidget {
  const _Streak({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: theme.colorScheme.secondary),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
