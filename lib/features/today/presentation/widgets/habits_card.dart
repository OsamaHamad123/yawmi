import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';
import '../../../../core/widgets/state_views.dart';
import 'count_stepper.dart';
import 'sleep_wake_row.dart';

/// Quran, gym, sleep/wake and (when their areas are active) focus + English.
class HabitsCard extends StatelessWidget {
  const HabitsCard({
    super.key,
    required this.day,
    required this.showFocus,
    required this.showEnglish,
    required this.onQuranPlus,
    required this.onQuranMinus,
    required this.onToggleGym,
    required this.onWakeNow,
    required this.onSleepNow,
    required this.onSetWake,
    required this.onSetSleep,
    required this.onFocusPlus,
    required this.onFocusMinus,
    required this.onEnglishPlus,
    required this.onEnglishMinus,
  });

  final DayLog day;
  final bool showFocus;
  final bool showEnglish;
  final VoidCallback onQuranPlus;
  final VoidCallback onQuranMinus;
  final VoidCallback onToggleGym;
  final VoidCallback onWakeNow;
  final VoidCallback onSleepNow;
  final TimeSetter onSetWake;
  final TimeSetter onSetSleep;
  final VoidCallback onFocusPlus;
  final VoidCallback onFocusMinus;
  final VoidCallback onEnglishPlus;
  final VoidCallback onEnglishMinus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: TodayStrings.habitsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CountStepper(
            icon: Icons.menu_book_rounded,
            label: TodayStrings.quranPages,
            value: day.quranPages,
            onIncrement: onQuranPlus,
            onDecrement: onQuranMinus,
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.fitness_center_rounded, color: theme.colorScheme.primary),
            title: const Text(TodayStrings.gym),
            value: day.gym,
            onChanged: (_) => onToggleGym(),
          ),
          if (showFocus) ...[
            const SizedBox(height: 4),
            CountStepper(
              icon: Icons.center_focus_strong_rounded,
              label: TodayStrings.focusSessions,
              value: day.focusSessions,
              onIncrement: onFocusPlus,
              onDecrement: onFocusMinus,
            ),
          ],
          if (showEnglish) ...[
            const SizedBox(height: 4),
            CountStepper(
              icon: Icons.translate_rounded,
              label: TodayStrings.englishMinutes,
              value: day.englishMinutes,
              onIncrement: onEnglishPlus,
              onDecrement: onEnglishMinus,
            ),
          ],
          const Divider(height: 24),
          SleepWakeRow(
            wakeAt: day.wakeAt,
            sleepAt: day.sleepAt,
            onWakeNow: onWakeNow,
            onSleepNow: onSleepNow,
            onSetWake: onSetWake,
            onSetSleep: onSetSleep,
          ),
        ],
      ),
    );
  }
}
