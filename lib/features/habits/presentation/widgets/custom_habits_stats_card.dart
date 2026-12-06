import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/habit_week.dart';
import '../custom_habits_cubit.dart';

/// Stats → "عاداتي": per custom habit, done of its due days in the last 7
/// and its habit strength (same rules as the built-in habits; off days are
/// not misses). Nothing when there are none.
class CustomHabitsStatsCard extends StatelessWidget {
  const CustomHabitsStatsCard({super.key, this.cubit});

  /// Injectable for tests; defaults to a fresh `sl<CustomHabitsCubit>()`.
  final CustomHabitsCubit Function()? cubit;

  @override
  Widget build(BuildContext context) {
    final create =
        cubit ?? (sl.isRegistered<CustomHabitsCubit>() ? sl.get<CustomHabitsCubit> : null);
    if (create == null) return const SizedBox.shrink();
    return BlocProvider<CustomHabitsCubit>(
      create: (_) {
        final c = create();
        unawaited(c.load());
        return c;
      },
      child: BlocBuilder<CustomHabitsCubit, CustomHabitsState>(
        builder: (context, s) {
          if (s.habits.isEmpty) return const SizedBox.shrink();
          final ds = context.ds;
          return Padding(
            padding: EdgeInsets.only(top: ds.space.x3),
            child: DsCard(
              title: HabitsStrings.statsTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final h in s.habits)
                    _Row(
                      title: h.title,
                      lastSeven: s.lastSeven[h.id] ?? (done: 0, due: 7),
                      score: s.strength[h.id]?.score ?? 0,
                      note: switch (s.strength[h.id]) {
                        final st? when st.missedLastDay => StatsStrings.missedYesterday,
                        final st? => StatsStrings.chain(st.chain),
                        null => StatsStrings.chain(0),
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.lastSeven,
    required this.score,
    required this.note,
  });

  final String title;
  final HabitTally lastSeven;
  final int score;
  final String note;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: ds.type.body)),
              Text(
                HabitsStrings.weekCount(lastSeven.done, lastSeven.due),
                style: ds.type.numeric(ds.type.label),
              ),
            ],
          ),
          SizedBox(height: ds.space.x1),
          DsProgressBar(
            value: score / 100,
            semanticLabel: '${StatsStrings.strength}: $title',
            semanticValue: '${StatsStrings.strengthValue(score)}. $note',
          ),
          Text(note, style: ds.type.caption.copyWith(color: ds.colors.inkMuted)),
        ],
      ),
    );
  }
}
