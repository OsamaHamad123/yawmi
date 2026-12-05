import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../notifications/domain/notification_prefs.dart';
import '../settings_cubit.dart';
import '../settings_state.dart';
import 'settings_group.dart';

/// Reminders. The five prayer switches live in a sub-sheet ("٥ من ٥ ‹")
/// instead of filling the screen (UX §1.7).
class NotificationsSection extends StatelessWidget {
  const NotificationsSection({super.key, required this.prefs});

  final NotificationPrefs prefs;

  static String prayerName(Prayer p) => switch (p) {
        Prayer.fajr => NotificationsStrings.fajr,
        Prayer.dhuhr => NotificationsStrings.dhuhr,
        Prayer.asr => NotificationsStrings.asr,
        Prayer.maghrib => NotificationsStrings.maghrib,
        Prayer.isha => NotificationsStrings.isha,
      };

  static String time(int h, int m) {
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return arNum('$h12:${m.toString().padLeft(2, '0')}') + (h < 12 ? ' ص' : ' م');
  }

  Future<void> _prayers(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return showDsSheet<void>(
      context: context,
      title: SettingsStrings.prayerAlerts,
      // The sheet is a new route: hand it the page's cubit explicitly.
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in Prayer.values)
                DsToggleTile(
                  title: prayerName(p),
                  value: state.prefs.prayerOn(p),
                  onChanged: (on) => cubit.setPrayer(p, on: on),
                ),
            ],
          ),
        ),
      ),
    );
  }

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
    final prayersOn = Prayer.values.where(prefs.prayerOn).length;
    return SettingsGroup(
      title: SettingsStrings.notificationsSection,
      children: [
        SettingsRow(
          title: SettingsStrings.prayerAlerts,
          icon: DsIcons.mosque,
          value: SettingsStrings.prayersOn(prayersOn),
          onTap: () => _prayers(context),
        ),
        DsToggleTile(
          title: SettingsStrings.morning,
          subtitle: SettingsStrings.morningTime,
          icon: DsIcons.sunHorizon,
          value: prefs.morning,
          onChanged: (on) => cubit.setMorning(on: on),
        ),
        DsToggleTile(
          title: SettingsStrings.logReminder,
          subtitle: SettingsStrings.logReminderTime,
          icon: DsIcons.notePencil,
          value: prefs.logReminder,
          onChanged: (on) => cubit.setLogReminder(on: on),
        ),
        DsToggleTile(
          title: SettingsStrings.windDown,
          icon: DsIcons.moonStars,
          value: prefs.windDown,
          onChanged: (on) => cubit.setWindDown(on: on),
        ),
        if (prefs.windDown)
          SettingsRow(
            title: SettingsStrings.windDownTime,
            icon: DsIcons.clock,
            value: time(prefs.windDownHour, prefs.windDownMinute),
            onTap: () => _pickWindDown(context),
          ),
        DsToggleTile(
          title: SettingsStrings.weeklyReview,
          subtitle: SettingsStrings.weeklyReviewTime,
          icon: DsIcons.calendar,
          value: prefs.weeklyReview,
          onChanged: (on) => cubit.setWeeklyReview(on: on),
        ),
        SettingsRow(
          title: SettingsStrings.requestPermission,
          subtitle: SettingsStrings.requestPermissionHint,
          icon: DsIcons.bell,
          onTap: cubit.requestPermission,
        ),
      ],
    );
  }
}
