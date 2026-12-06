import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../settings/presentation/widgets/settings_group.dart';
import '../prayer_prefs_cubit.dart';
import 'prayer_pickers.dart';

/// Settings → الصلاة: city / own coordinates, calculation method and the
/// day-boundary hour. Without a registered [PrayerPrefsCubit] (tests) the
/// method row shows the default and the boundary row is hidden.
class PrayerSettingsGroup extends StatelessWidget {
  const PrayerSettingsGroup({super.key, required this.cityId, required this.onCity, this.cubit});

  /// `profiles.city` (a list id or an encoded custom place).
  final String cityId;
  final Future<void> Function(PrayerCity city) onCity;

  /// Injectable for tests; defaults to a fresh `sl<PrayerPrefsCubit>()`.
  final PrayerPrefsCubit Function()? cubit;

  @override
  Widget build(BuildContext context) {
    final create = cubit ?? (sl.isRegistered<PrayerPrefsCubit>() ? sl.get<PrayerPrefsCubit> : null);
    if (create == null) return _Group(cityId: cityId, onCity: onCity, prefs: null);
    return BlocProvider<PrayerPrefsCubit>(
      create: (_) => create(),
      child: BlocBuilder<PrayerPrefsCubit, PrayerPrefsState>(
        builder: (context, s) => _Group(cityId: cityId, onCity: onCity, prefs: s),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.cityId, required this.onCity, required this.prefs});

  final String cityId;
  final Future<void> Function(PrayerCity city) onCity;
  final PrayerPrefsState? prefs;

  Future<void> _pickCity(BuildContext context) async {
    final picked = await showPrayerCityPicker(context, current: PrayerCities.byId(cityId));
    if (picked != null) await onCity(picked);
  }

  Future<void> _pickMethod(BuildContext context, PrayerMethod current) async {
    final cubit = context.read<PrayerPrefsCubit>();
    final picked = await showPrayerMethodPicker(context, current);
    if (picked != null) await cubit.setMethod(picked);
  }

  Future<void> _pickBoundary(BuildContext context, int current) async {
    final cubit = context.read<PrayerPrefsCubit>();
    final picked = await showDayBoundaryPicker(context, current);
    if (picked != null) await cubit.setBoundaryHour(picked);
  }

  @override
  Widget build(BuildContext context) {
    final city = PrayerCities.byId(cityId);
    final p = prefs;
    final method = p?.method ?? PrayerMethod.fallback;
    return SettingsGroup(
      title: SettingsStrings.prayerSection,
      children: [
        SettingsRow(
          key: const ValueKey('settings-prayer-city'),
          title: SettingsStrings.city,
          icon: DsIcons.mapPin,
          value: city.nameAr.isEmpty ? PrayerStrings.customFallbackName : city.nameAr,
          onTap: () => unawaited(_pickCity(context)),
        ),
        SettingsRow(
          key: const ValueKey('settings-prayer-method'),
          title: SettingsStrings.method,
          icon: DsIcons.mosque,
          value: PrayerStrings.methodName(method),
          onTap: p == null ? null : () => unawaited(_pickMethod(context, method)),
        ),
        if (p != null)
          SettingsRow(
            key: const ValueKey('settings-day-boundary'),
            title: PrayerStrings.boundaryTitle,
            icon: DsIcons.moonStars,
            value: PrayerStrings.hour(p.boundaryHour),
            onTap: () => unawaited(_pickBoundary(context, p.boundaryHour)),
          ),
      ],
    );
  }
}
