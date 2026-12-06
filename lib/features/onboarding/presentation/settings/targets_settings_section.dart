import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../settings/presentation/widgets/settings_group.dart';
import '../../domain/onboarding_targets.dart';
import 'targets_settings_cubit.dart';

/// Settings → "أهدافي". Self-contained (its own cubit) so the settings page
/// only mounts it; hidden when the feature is not registered (tests that
/// pump Settings without DI).
class TargetsSettingsSection extends StatelessWidget {
  const TargetsSettingsSection({super.key});

  @override
  Widget build(BuildContext context) => !sl.isRegistered<TargetsSettingsCubit>()
      ? const SizedBox.shrink()
      : BlocProvider(create: (_) => sl<TargetsSettingsCubit>(), child: const TargetsRows());
}

@visibleForTesting
class TargetsRows extends StatelessWidget {
  const TargetsRows({super.key});

  static String _gymValue(OnboardingTargets t) => t.gymWeekdays.isEmpty
      ? OnboardingStrings.goalNoGym
      : OnboardingStrings.gymDaysValue(t.gymWeekdays.length);

  Future<void> _pickQuran(BuildContext context) {
    final cubit = context.read<TargetsSettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: OnboardingStrings.targetQuran,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<TargetsSettingsCubit, OnboardingTargets>(
          builder: (context, t) => DsStepper(
            key: const ValueKey('goal-quran-stepper'),
            value: t.quranPagesPerDay,
            label: OnboardingStrings.targetQuran,
            unit: OnboardingStrings.goalQuranValue,
            min: OnboardingTargets.quranRange.min,
            max: OnboardingTargets.quranRange.max,
            onChanged: (v) => unawaited(cubit.setQuranPages(v)),
          ),
        ),
      ),
    );
  }

  Future<void> _pickGym(BuildContext context) {
    final cubit = context.read<TargetsSettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: OnboardingStrings.goalGymDays,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<TargetsSettingsCubit, OnboardingTargets>(
          builder: (context, t) {
            final ds = context.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: ds.space.x2,
                  runSpacing: ds.space.x2,
                  children: [
                    for (final (day, name) in OnboardingStrings.gymPickerDays)
                      DsChip(
                        key: ValueKey('goal-gym-$day'),
                        label: name,
                        selected: t.gymWeekdays.contains(day),
                        onSelected: (_) => unawaited(cubit.toggleGymDay(day)),
                      ),
                  ],
                ),
                SizedBox(height: ds.space.x2),
                Text(
                  OnboardingStrings.goalGymHint,
                  style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickSleep(BuildContext context, OnboardingTargets t) async {
    final cubit = context.read<TargetsSettingsCubit>();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: t.sleepMinutes ~/ 60, minute: t.sleepMinutes % 60),
    );
    if (picked != null) await cubit.setSleepMinutes(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TargetsSettingsCubit>().state;
    return SettingsGroup(
      title: OnboardingStrings.goalsSection,
      children: [
        SettingsRow(
          key: const ValueKey('row-goal-quran'),
          title: OnboardingStrings.targetQuran,
          subtitle: OnboardingStrings.goalsHint,
          icon: DsIcons.bookOpen,
          value: OnboardingStrings.quranPerDay(t.quranPagesPerDay),
          onTap: () => unawaited(_pickQuran(context)),
        ),
        SettingsRow(
          key: const ValueKey('row-goal-gym'),
          title: OnboardingStrings.goalGymDays,
          icon: DsIcons.barbell,
          value: _gymValue(t),
          onTap: () => unawaited(_pickGym(context)),
        ),
        SettingsRow(
          key: const ValueKey('row-goal-sleep'),
          title: OnboardingStrings.targetSleep,
          icon: DsIcons.moon,
          value: OnboardingStrings.time(t.sleepMinutes),
          onTap: () => unawaited(_pickSleep(context, t)),
        ),
      ],
    );
  }
}
