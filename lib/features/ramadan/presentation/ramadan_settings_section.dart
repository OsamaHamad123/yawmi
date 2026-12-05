import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../settings/presentation/widgets/settings_group.dart';
import '../domain/ramadan_prefs.dart';
import 'ramadan_settings_cubit.dart';

/// Settings → "التاريخ الهجري ورمضان" (F3 + F4). Self-contained (its own
/// cubit) so the settings page only mounts it; hidden when the feature is
/// not registered (tests that pump Settings without DI).
class RamadanSettingsSection extends StatelessWidget {
  const RamadanSettingsSection({super.key, this.today});

  /// "Today" for the Hijri preview; defaults to the clock.
  final DateTime? today;

  @override
  Widget build(BuildContext context) => !sl.isRegistered<RamadanSettingsCubit>()
      ? const SizedBox.shrink()
      : BlocProvider(
          create: (_) => sl<RamadanSettingsCubit>(),
          child: _RamadanRows(today: today ?? DateTime.now()),
        );
}

class _RamadanRows extends StatelessWidget {
  const _RamadanRows({required this.today});

  final DateTime today;

  static String _modeLabel(RamadanMode m) => switch (m) {
    RamadanMode.auto => RamadanStrings.modeAuto,
    RamadanMode.on => RamadanStrings.modeOn,
    RamadanMode.off => RamadanStrings.modeOff,
  };

  String _hijri(RamadanPrefs p) {
    final h = p.hijriOf(today);
    return RamadanStrings.hijriDate(h.day, h.month, h.year);
  }

  Future<void> _pickAdjust(BuildContext context) {
    final cubit = context.read<RamadanSettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: RamadanStrings.hijriAdjust,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<RamadanSettingsCubit, RamadanPrefs>(
          builder: (context, p) {
            final ds = context.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(RamadanStrings.adjustPreview(_hijri(p)), style: ds.type.bodyL),
                SizedBox(height: ds.space.x3),
                Wrap(
                  spacing: ds.space.x2,
                  runSpacing: ds.space.x2,
                  children: [
                    for (var d = -RamadanPrefs.maxAdjust; d <= RamadanPrefs.maxAdjust; d++)
                      DsChip(
                        key: ValueKey('hijri-adjust-$d'),
                        label: RamadanStrings.adjustValue(d),
                        selected: p.hijriAdjust == d,
                        onSelected: (_) => unawaited(cubit.setAdjust(d)),
                      ),
                  ],
                ),
                SizedBox(height: ds.space.x2),
                Text(
                  RamadanStrings.hijriAdjustHint,
                  style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickMode(BuildContext context) {
    final cubit = context.read<RamadanSettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: RamadanStrings.mode,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<RamadanSettingsCubit, RamadanPrefs>(
          builder: (context, p) {
            final ds = context.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: ds.space.x2,
                  children: [
                    for (final m in RamadanMode.values)
                      DsChip(
                        key: ValueKey('ramadan-mode-${m.name}'),
                        label: _modeLabel(m),
                        selected: p.mode == m,
                        onSelected: (_) => unawaited(cubit.setMode(m)),
                      ),
                  ],
                ),
                SizedBox(height: ds.space.x2),
                Text(
                  RamadanStrings.modeHint,
                  style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RamadanSettingsCubit>();
    final p = context.watch<RamadanSettingsCubit>().state;
    return SettingsGroup(
      title: RamadanStrings.section,
      children: [
        SettingsRow(
          key: const ValueKey('row-hijri-adjust'),
          title: RamadanStrings.hijriAdjust,
          subtitle: _hijri(p),
          icon: DsIcons.calendarBlank,
          value: RamadanStrings.adjustValue(p.hijriAdjust),
          onTap: () => _pickAdjust(context),
        ),
        SettingsRow(
          key: const ValueKey('row-ramadan-mode'),
          title: RamadanStrings.mode,
          subtitle: RamadanStrings.modeHint,
          icon: DsIcons.moonStars,
          value: _modeLabel(p.mode),
          onTap: () => _pickMode(context),
        ),
        DsToggleTile(
          title: RamadanStrings.suhoorReminder,
          subtitle: RamadanStrings.suhoorReminderHint(p.suhoorMinutes),
          icon: DsIcons.alarm,
          value: p.suhoorReminder,
          onChanged: (on) => unawaited(cubit.setSuhoorReminder(on: on)),
        ),
        SettingsRow(
          key: const ValueKey('row-ramadan-quran'),
          title: RamadanStrings.quranTargetSetting,
          subtitle: RamadanStrings.quranTargetHint,
          icon: DsIcons.bookOpen,
          value: RamadanStrings.quranTargetValue(p.quranTarget),
          onTap: () => unawaited(cubit.cycleQuranTarget()),
        ),
      ],
    );
  }
}
