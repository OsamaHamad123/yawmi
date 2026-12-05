import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/stats_calculator.dart';

/// Quran · gym · focus · English for the period, two per row. A zero is a
/// friendly line ("لسا ما في قراءة بهالفترة"), not a big "٠".
class HabitCards extends StatelessWidget {
  const HabitCards({super.key, required this.summary, required this.gymThisWeek});

  final StatsSummary summary;
  final int gymThisWeek;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = summary;
    final cards = [
      _HabitCard(
        icon: DsIcons.bookOpen,
        label: StatsStrings.quran,
        value: s.quranTotal == 0 ? null : StatsStrings.pages(s.quranTotal),
        caption: s.quranAvg.round() == 0
            ? null
            : StatsStrings.quranAvg(StatsStrings.pages(s.quranAvg.round())),
        empty: StatsStrings.quranEmpty,
      ),
      _HabitCard(
        icon: DsIcons.barbell,
        label: StatsStrings.gym,
        value: s.gymCount == 0 ? null : StatsStrings.times(s.gymCount),
        caption: StatsStrings.gymThisWeek(gymThisWeek),
        empty: StatsStrings.gymEmpty,
      ),
      _HabitCard(
        icon: DsIcons.timer,
        label: StatsStrings.focus,
        value: s.focusTotal == 0 ? null : StatsStrings.sessions(s.focusTotal),
        empty: StatsStrings.focusEmpty,
      ),
      _HabitCard(
        icon: DsIcons.translate,
        label: StatsStrings.english,
        value: s.englishTotal == 0 ? null : StatsStrings.minutes(s.englishTotal),
        empty: StatsStrings.englishEmpty,
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < cards.length; i += 2) ...[
          if (i > 0) SizedBox(height: ds.space.x3),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[i]),
                SizedBox(width: ds.space.x3),
                Expanded(child: cards[i + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.empty,
    this.caption,
  });

  final IconData icon;
  final String label;

  /// Null = nothing logged in the period.
  final String? value;
  final String empty;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return DsCard(
      semanticLabel: '$label: ${value ?? empty}${caption == null ? '' : '. $caption'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DsIcon(icon, size: 20, color: c.primary),
              SizedBox(width: ds.space.x2),
              Expanded(child: Text(label, style: ds.type.label)),
            ],
          ),
          SizedBox(height: ds.space.x2),
          if (value != null)
            Text(value!, style: ds.type.numeric(ds.type.headline))
          else
            Text(empty, style: ds.type.body.copyWith(color: c.inkMuted)),
          if (caption != null) ...[
            SizedBox(height: ds.space.x1),
            Text(caption!, style: ds.type.caption.copyWith(color: c.inkMuted)),
          ],
        ],
      ),
    );
  }
}
