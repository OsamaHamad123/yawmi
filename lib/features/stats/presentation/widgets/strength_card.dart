import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/habit_score.dart';
import '../stats_state.dart';

/// "قوة العادة": replaces the v1 streaks card. A slow-moving score per
/// habit + a chain that forgives one missed day. Primary color only (the
/// v1 amber icons read like alerts, UX §1.6).
class StrengthCard extends StatelessWidget {
  const StrengthCard({super.key, required this.habits});

  final Map<StatsHabit, HabitStrength> habits;

  static String name(StatsHabit h) => switch (h) {
        StatsHabit.prayers => StatsStrings.habitPrayers,
        StatsHabit.quran => StatsStrings.habitQuran,
        StatsHabit.focus => StatsStrings.habitFocus,
        StatsHabit.english => StatsStrings.habitEnglish,
      };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final entries = habits.entries.where((e) => e.value.hasData).toList();
    return DsCard(
      title: StatsStrings.strength,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(StatsStrings.strengthHint, style: ds.type.caption.copyWith(color: c.inkMuted)),
          SizedBox(height: ds.space.x3),
          if (entries.isEmpty)
            Text(StatsStrings.noData, style: ds.type.body.copyWith(color: c.inkMuted))
          else
            for (final e in entries) _Row(label: name(e.key), strength: e.value),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.strength});

  final String label;
  final HabitStrength strength;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final note = strength.missedLastDay
        ? StatsStrings.missedYesterday
        : StatsStrings.chain(strength.chain);
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: ds.type.body)),
              Text(
                StatsStrings.strengthValue(strength.score),
                style: ds.type.numeric(ds.type.label),
              ),
            ],
          ),
          SizedBox(height: ds.space.x1),
          DsProgressBar(
            value: strength.score / 100,
            semanticLabel: '${StatsStrings.strength}: $label',
            semanticValue: '${StatsStrings.strengthValue(strength.score)}. $note',
          ),
          Text(note, style: ds.type.caption.copyWith(color: c.inkMuted)),
        ],
      ),
    );
  }
}
