import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';
import 'today_format.dart';

typedef TimeSetter = void Function(int hour, int minute);

/// Woke/slept times (tap to edit) + one-tap "now" buttons.
class SleepWakeRow extends StatelessWidget {
  const SleepWakeRow({
    super.key,
    required this.wakeAt,
    required this.sleepAt,
    required this.onWakeNow,
    required this.onSleepNow,
    required this.onSetWake,
    required this.onSetSleep,
  });

  final String? wakeAt;
  final String? sleepAt;
  final VoidCallback onWakeNow;
  final VoidCallback onSleepNow;
  final TimeSetter onSetWake;
  final TimeSetter onSetSleep;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: _TimeColumn(
              label: TodayStrings.wokeAt,
              icon: Icons.wb_twilight_rounded,
              value: wakeAt,
              buttonLabel: TodayStrings.wakeNow,
              onNow: onWakeNow,
              onPick: onSetWake,
              fallback: const TimeOfDay(hour: 6, minute: 0),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _TimeColumn(
              label: TodayStrings.sleptAt,
              icon: Icons.bedtime_outlined,
              value: sleepAt,
              buttonLabel: TodayStrings.sleepNow,
              onNow: onSleepNow,
              onPick: onSetSleep,
              fallback: const TimeOfDay(hour: 23, minute: 0),
            ),
          ),
        ],
      );
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.label,
    required this.icon,
    required this.value,
    required this.buttonLabel,
    required this.onNow,
    required this.onPick,
    required this.fallback,
  });

  final String label;
  final IconData icon;
  final String? value;
  final String buttonLabel;
  final VoidCallback onNow;
  final TimeSetter onPick;
  final TimeOfDay fallback;

  Future<void> _pick(BuildContext context) async {
    final t = Dates.parseTime(value);
    final picked = await showTimePicker(
      context: context,
      initialTime: t == null ? fallback : TimeOfDay(hour: t.hour, minute: t.minute),
    );
    if (picked != null) onPick(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The time itself is the button that opens the picker.
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _pick(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.edit_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    TodayFormat.clock(value),
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FilledButton.tonal(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: onNow,
          child: Text(buttonLabel),
        ),
      ],
    );
  }
}
