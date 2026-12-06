import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../settings/presentation/widgets/settings_group.dart';
import '../../domain/today_tile_prefs.dart';
import 'today_tiles_settings_cubit.dart';

/// Settings → "مربعات اليوم": per tile auto / always / hidden. Self-contained
/// (its own cubit) so the settings page only mounts it; hidden when the
/// feature is not registered (tests that pump Settings without DI).
class TodayTilesSettingsSection extends StatelessWidget {
  const TodayTilesSettingsSection({super.key});

  @override
  Widget build(BuildContext context) => !sl.isRegistered<TodayTilesSettingsCubit>()
      ? const SizedBox.shrink()
      : BlocProvider(create: (_) => sl<TodayTilesSettingsCubit>(), child: const TodayTilesRows());
}

/// The rows (exposed for widget tests with a provided cubit).
class TodayTilesRows extends StatelessWidget {
  const TodayTilesRows({super.key});

  static String label(TileVisibility v) => switch (v) {
    TileVisibility.auto => TodayStrings.tileAuto,
    TileVisibility.always => TodayStrings.tileAlways,
    TileVisibility.hidden => TodayStrings.tileHidden,
  };

  static String title(TodayTileKind k) => switch (k) {
    TodayTileKind.quran => TodayStrings.quran,
    TodayTileKind.outreach => TodayStrings.outreach,
    TodayTileKind.gym => TodayStrings.gym,
    TodayTileKind.wakeSleep => TodayStrings.wakeSleepTile,
    TodayTileKind.focus => TodayStrings.focus,
    TodayTileKind.english => TodayStrings.english,
  };

  static IconData icon(TodayTileKind k) => switch (k) {
    TodayTileKind.quran => DsIcons.bookOpen,
    TodayTileKind.outreach => DsIcons.briefcase,
    TodayTileKind.gym => DsIcons.barbell,
    TodayTileKind.wakeSleep => DsIcons.sun,
    TodayTileKind.focus => DsIcons.target,
    TodayTileKind.english => DsIcons.translate,
  };

  Future<void> _pick(BuildContext context, TodayTileKind kind) {
    final cubit = context.read<TodayTilesSettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: title(kind),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<TodayTilesSettingsCubit, TodayTilePrefs>(
          builder: (context, p) {
            final ds = context.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: ds.space.x2,
                  runSpacing: ds.space.x2,
                  children: [
                    for (final v in TileVisibility.values)
                      DsChip(
                        key: ValueKey('tile-vis-${kind.name}-${v.name}'),
                        label: label(v),
                        selected: p.of(kind) == v,
                        onSelected: (_) => unawaited(cubit.set(kind, v)),
                      ),
                  ],
                ),
                SizedBox(height: ds.space.x2),
                Text(
                  TodayStrings.tileVisibilityHint,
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
    final p = context.watch<TodayTilesSettingsCubit>().state;
    return SettingsGroup(
      title: TodayStrings.tilesSection,
      children: [
        for (final k in TodayTileKind.values)
          SettingsRow(
            key: ValueKey('row-tile-${k.name}'),
            title: title(k),
            icon: icon(k),
            value: label(p.of(k)),
            onTap: () => _pick(context, k),
          ),
      ],
    );
  }
}
