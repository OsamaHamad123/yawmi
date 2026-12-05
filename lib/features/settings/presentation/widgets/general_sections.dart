import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../money/presentation/widgets/limits_sheet.dart';
import '../../../money/presentation/widgets/money_format.dart';
import '../../../money/presentation/widgets/rate_sheet.dart';
import '../settings_cubit.dart';
import '../settings_state.dart';
import '../sync_cubit.dart';
import 'settings_group.dart';

/// Account: who is signed in is implicit (single user); what matters is
/// whether everything reached the server.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    return BlocBuilder<SyncSectionCubit, SyncSectionState>(
      builder: (context, sync) {
        final (String text, IconData icon, Color color) = sync.deadLetters.isNotEmpty
            ? (SettingsStrings.failedWrites(sync.deadLetters.length), DsIcons.warningCircle, c.warning)
            : sync.pending > 0
                ? (SettingsStrings.pendingWrites(sync.pending), DsIcons.cloudArrowUp, c.inkMuted)
                : (SettingsStrings.synced, DsIcons.cloudCheck, c.success);
        return SettingsGroup(
          title: SettingsStrings.accountSection,
          children: [
            DsListRow(
              title: SettingsStrings.account,
              subtitle: text,
              leadingIcon: DsIcons.userCircle,
              trailing: DsIcon(icon, color: color, size: 22),
            ),
          ],
        );
      },
    );
  }
}

class ProgramSection extends StatelessWidget {
  const ProgramSection({super.key, required this.programStart});

  final DateTime programStart;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final picked = await showDatePicker(
      context: context,
      initialDate: programStart,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) await cubit.setProgramStart(picked);
  }

  @override
  Widget build(BuildContext context) => SettingsGroup(
        title: SettingsStrings.programSection,
        children: [
          SettingsRow(
            title: SettingsStrings.programStart,
            icon: DsIcons.flag,
            // MaterialLocalizations already knows Arabic month names.
            value: arNum(MaterialLocalizations.of(context).formatMediumDate(programStart)),
            onTap: () => _pick(context),
          ),
        ],
      );
}

class PrayerSection extends StatelessWidget {
  const PrayerSection({super.key, required this.cityId});

  final String cityId;

  Future<void> _pickCity(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final current = PrayerCities.byId(cityId);
    final picked = await showDsSheet<PrayerCity>(
      context: context,
      title: SettingsStrings.city,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final city in PrayerCities.all)
            DsListRow(
              title: city.nameAr,
              leadingIcon: DsIcons.mapPin,
              trailing: city.id == current.id
                  ? DsIcon(DsIconsBold.check, color: ctx.ds.colors.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(city),
            ),
        ],
      ),
    );
    if (picked != null) await cubit.setCity(picked);
  }

  @override
  Widget build(BuildContext context) => SettingsGroup(
        title: SettingsStrings.prayerSection,
        children: [
          SettingsRow(
            title: SettingsStrings.city,
            icon: DsIcons.mapPin,
            value: PrayerCities.byId(cityId).nameAr,
            onTap: () => _pickCity(context),
          ),
          const SettingsRow(
            title: SettingsStrings.method,
            icon: DsIcons.mosque,
            value: SettingsStrings.methodName,
          ),
        ],
      );
}

class MoneySection extends StatelessWidget {
  const MoneySection({super.key, required this.state});

  final SettingsState state;

  Future<void> _rate(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final rate = await showRateSheet(context, initial: state.profile.usdEgpRate);
    if (rate == null) return;
    await cubit.setUsdRate(rate);
    if (context.mounted) showDsUndoSnackBar(context, message: SettingsStrings.rateSaved);
  }

  Future<void> _limits(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final limits = await showLimitsSheet(context, current: state.limits);
    if (limits == null) return;
    await cubit.setLimits(limits);
    if (context.mounted) showDsUndoSnackBar(context, message: SettingsStrings.limitsSaved);
  }

  @override
  Widget build(BuildContext context) {
    final rate = state.profile.usdEgpRate;
    return SettingsGroup(
      title: SettingsStrings.moneySection,
      children: [
        SettingsRow(
          title: SettingsStrings.usdRate,
          icon: DsIcons.currencyDollar,
          value: rate == null ? SettingsStrings.noRate : SettingsStrings.rateValue(MoneyFormat.number(rate)),
          onTap: () => _rate(context),
        ),
        SettingsRow(
          title: SettingsStrings.limits,
          icon: DsIcons.piggyBank,
          value: SettingsStrings.limitsCount(state.limits.length),
          onTap: () => _limits(context),
        ),
      ],
    );
  }
}

class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key, required this.haptics});

  final bool haptics;

  @override
  Widget build(BuildContext context) => SettingsGroup(
        title: SettingsStrings.appearanceSection,
        children: [
          DsToggleTile(
            title: SettingsStrings.haptics,
            subtitle: SettingsStrings.hapticsHint,
            icon: DsIcons.lightning,
            value: haptics,
            onChanged: (on) => context.read<SettingsCubit>().setHaptics(on: on),
          ),
        ],
      );
}

class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) => const SettingsGroup(
        title: SettingsStrings.aboutSection,
        children: [
          SettingsRow(
            title: SettingsStrings.appName,
            subtitle: SettingsStrings.aboutLine,
            icon: DsIcons.plant,
            value: '${SettingsStrings.versionLabel} ${SettingsStrings.appVersion}',
          ),
        ],
      );
}
