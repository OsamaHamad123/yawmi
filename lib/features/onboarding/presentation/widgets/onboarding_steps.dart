import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/widgets/yawmi_mark.dart';
import '../../../notifications/domain/notification_permission.dart';
import '../../domain/onboarding_targets.dart';
import '../onboarding_cubit.dart';
import '../onboarding_state.dart';

/// Title + one-line explanation, shared by the question steps.
class _StepHeader extends StatelessWidget {
  const _StepHeader(this.title, [this.subtitle]);

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A big (56dp) single-choice row.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    selected: selected,
    onTap: onTap,
    leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked),
    title: Text(title),
    trailing: trailing == null ? null : Text(trailing!),
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text, {this.icon = Icons.check});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

// ---------------------------------------------------------------- O1 welcome

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: 32),
        // TODO(WS-H): swap for DaabMark once the design system ships it.
        const YawmiMark(size: 88, sunHeight: 0.7),
        const SizedBox(height: 20),
        Text(
          OnboardingStrings.welcomeTitle,
          style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          OnboardingStrings.welcomeTagline,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 28),
        for (final b in OnboardingStrings.welcomeBullets) _Bullet(b, icon: Icons.circle),
      ],
    );
  }
}

// ---------------------------------------------------------- O3 program start

class ProgramStartStep extends StatelessWidget {
  const ProgramStartStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final choices = cubit.sundayChoices;
    final custom = !choices.contains(state.programStart);
    final preview = cubit.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(OnboardingStrings.startTitle, OnboardingStrings.startSubtitle),
        if (custom)
          _ChoiceTile(
            title: OnboardingStrings.startChosen,
            trailing: OnboardingStrings.date(state.programStart),
            selected: true,
            onTap: () {},
          ),
        for (final (i, d) in choices.indexed)
          _ChoiceTile(
            title: i == 0 ? OnboardingStrings.startNextSunday : OnboardingStrings.startSundayAfter,
            trailing: OnboardingStrings.date(d),
            selected: d == state.programStart,
            onTap: () => cubit.setProgramStart(d),
          ),
        ListTile(
          minTileHeight: 56,
          leading: const Icon(Icons.calendar_month_outlined),
          title: const Text(OnboardingStrings.startOther),
          onTap: () => _pickOther(context, cubit),
        ),
        const SizedBox(height: 16),
        Text(
          OnboardingStrings.startPreview(preview.week, preview.phase),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  Future<void> _pickOther(BuildContext context, OnboardingCubit cubit) async {
    final today = cubit.today;
    final first = Dates.addDays(today, -365);
    final last = Dates.addDays(today, 365);
    var initial = state.programStart;
    if (initial.isBefore(first) || initial.isAfter(last)) initial = cubit.sundayChoices.first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      // Weeks run Sunday → Saturday, so only Sundays can be picked.
      selectableDayPredicate: (d) => d.weekday == DateTime.sunday,
    );
    if (picked != null) await cubit.setProgramStart(picked);
  }
}

// ------------------------------------------------------------------ O4 city

class CityStep extends StatelessWidget {
  const CityStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(OnboardingStrings.cityTitle, OnboardingStrings.citySubtitle),
        for (final city in PrayerCities.popular)
          _ChoiceTile(
            title: city.nameAr,
            selected: city.id == state.cityId,
            onTap: () => cubit.setCity(city.id),
          ),
        const SizedBox(height: 12),
        Text(
          OnboardingStrings.cityMethod,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- targets

class TargetsStep extends StatelessWidget {
  const TargetsStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final t = state.targets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(OnboardingStrings.targetsTitle, OnboardingStrings.targetsSubtitle),
        _CounterRow(
          label: OnboardingStrings.targetQuran,
          value: t.quranPagesPerDay,
          min: OnboardingTargets.quranRange.min,
          max: OnboardingTargets.quranRange.max,
          onChanged: (v) => cubit.setTargets(t.copyWith(quranPagesPerDay: v)),
        ),
        _CounterRow(
          label: OnboardingStrings.targetGym,
          value: t.gymDaysPerWeek,
          min: OnboardingTargets.gymRange.min,
          max: OnboardingTargets.gymRange.max,
          onChanged: (v) => cubit.setTargets(t.copyWith(gymDaysPerWeek: v)),
        ),
        ListTile(
          minTileHeight: 56,
          contentPadding: EdgeInsets.zero,
          title: const Text(OnboardingStrings.targetSleep),
          trailing: OutlinedButton(
            onPressed: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: t.sleepMinutes ~/ 60, minute: t.sleepMinutes % 60),
              );
              if (picked != null) {
                await cubit.setTargets(t.copyWith(sleepMinutes: picked.hour * 60 + picked.minute));
              }
            },
            child: Text(OnboardingStrings.time(t.sleepMinutes)),
          ),
        ),
      ],
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 44,
          child: Text(
            arNum(value),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton.outlined(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
  );
}

// --------------------------------------------------------- O5 notifications

class NotificationsStep extends StatelessWidget {
  const NotificationsStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(OnboardingStrings.notifTitle),
        // A mock of the real prayer notification: shows the value before
        // the system dialog asks (pre-permission pattern).
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined, size: 20),
                    const SizedBox(width: 8),
                    Text(OnboardingStrings.notifPreviewTitle, style: theme.textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Chip(
                      avatar: Icon(Icons.check, size: 18),
                      label: Text(OnboardingStrings.notifPreviewDone),
                    ),
                    SizedBox(width: 8),
                    Chip(label: Text(OnboardingStrings.notifPreviewLater)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final b in OnboardingStrings.notifBullets) _Bullet(b),
        const SizedBox(height: 8),
        Text(
          switch (state.permission) {
            NotificationPermissionStatus.granted => OnboardingStrings.notifGranted,
            _ => OnboardingStrings.notifControlLater,
          },
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ O6 done

class DoneStep extends StatelessWidget {
  const DoneStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = state.targets;
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(Icons.wb_sunny_outlined, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          OnboardingStrings.doneTitle,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          state.saveFailed ? OnboardingStrings.saveFailed : OnboardingStrings.doneSubtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        _Bullet(OnboardingStrings.doneStart(OnboardingStrings.date(state.programStart))),
        _Bullet(PrayerCities.byId(state.cityId).nameAr),
        _Bullet('${OnboardingStrings.targetQuran}: ${arNum(t.quranPagesPerDay)}'),
        _Bullet('${OnboardingStrings.targetGym}: ${arNum(t.gymDaysPerWeek)}'),
        if (state.permission == NotificationPermissionStatus.denied)
          const _Bullet(OnboardingStrings.notifDenied, icon: Icons.notifications_off_outlined),
      ],
    );
  }
}
