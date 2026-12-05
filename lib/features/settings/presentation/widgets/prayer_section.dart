import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/widgets/state_views.dart';
import '../settings_cubit.dart';
import 'settings_tile.dart';

class PrayerSection extends StatelessWidget {
  const PrayerSection({super.key, required this.cityId});

  final String cityId;

  @override
  Widget build(BuildContext context) => SectionCard(
        title: SettingsStrings.prayerSection,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: PrayerCities.byId(cityId).id,
              decoration: const InputDecoration(
                labelText: SettingsStrings.city,
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              items: [
                for (final c in PrayerCities.all)
                  DropdownMenuItem(value: c.id, child: Text(c.nameAr)),
              ],
              onChanged: (id) {
                if (id != null) context.read<SettingsCubit>().setCity(PrayerCities.byId(id));
              },
            ),
            const SizedBox(height: 8),
            const SettingsTile(
              icon: Icons.calculate_outlined,
              title: SettingsStrings.method,
              subtitle: SettingsStrings.methodName,
            ),
          ],
        ),
      );
}
