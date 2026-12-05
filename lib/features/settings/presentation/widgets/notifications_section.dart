import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../notifications/domain/notification_prefs.dart';
import '../settings_cubit.dart';
import 'settings_tile.dart';

class NotificationsSection extends StatelessWidget {
  const NotificationsSection({super.key, required this.prefs});

  final NotificationPrefs prefs;

  static String _prayerName(Prayer p) => switch (p) {
        Prayer.fajr => NotificationsStrings.fajr,
        Prayer.dhuhr => NotificationsStrings.dhuhr,
        Prayer.asr => NotificationsStrings.asr,
        Prayer.maghrib => NotificationsStrings.maghrib,
        Prayer.isha => NotificationsStrings.isha,
      };

  Future<void> _pickWindDown(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: prefs.windDownHour, minute: prefs.windDownMinute),
    );
    if (picked != null) await cubit.setWindDownTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    final windDownTime = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: prefs.windDownHour, minute: prefs.windDownMinute),
    );
    return SectionCard(
      title: SettingsStrings.notificationsSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(SettingsStrings.prayerAlerts, style: Theme.of(context).textTheme.labelLarge),
          for (final p in Prayer.values)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_prayerName(p)),
              value: prefs.prayerOn(p),
              onChanged: (on) => cubit.setPrayer(p, on: on),
            ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(SettingsStrings.morning),
            value: prefs.morning,
            onChanged: (on) => cubit.setMorning(on: on),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(SettingsStrings.logReminder),
            value: prefs.logReminder,
            onChanged: (on) => cubit.setLogReminder(on: on),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(SettingsStrings.windDown),
            value: prefs.windDown,
            onChanged: (on) => cubit.setWindDown(on: on),
          ),
          if (prefs.windDown)
            SettingsTile(
              icon: Icons.bedtime_outlined,
              title: windDownTime,
              trailing: const Icon(Icons.schedule),
              onTap: () => _pickWindDown(context),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(SettingsStrings.weeklyReview),
            value: prefs.weeklyReview,
            onChanged: (on) => cubit.setWeeklyReview(on: on),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: cubit.requestPermission,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text(SettingsStrings.requestPermission),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      ),
    );
  }
}
