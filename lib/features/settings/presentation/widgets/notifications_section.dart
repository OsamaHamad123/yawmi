import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../notifications/domain/notification_plan.dart';
import '../../../notifications/domain/notification_prefs.dart';
import '../settings_cubit.dart';
import '../settings_state.dart';
import 'settings_group.dart';

/// Reminders. The five prayer switches live in a sub-sheet ("٥ من ٥ ‹")
/// instead of filling the screen (UX §1.7).
class NotificationsSection extends StatelessWidget {
  const NotificationsSection({super.key, required this.prefs, this.exactPrayers});

  final NotificationPrefs prefs;

  /// See [SettingsState.exactPrayers]; null hides the row.
  final bool? exactPrayers;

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

  /// Time picker for one reminder; [save] gets the picked hour + minute.
  Future<void> _pickTime(
    BuildContext context,
    int hour,
    int minute,
    Future<void> Function(int hour, int minute) save,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (picked != null) await save(picked.hour, picked.minute);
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
        if (exactPrayers case final exact?)
          SettingsRow(
            key: const ValueKey('exact-prayers'),
            title: SettingsStrings.exactPrayers,
            subtitle: exact ? SettingsStrings.exactPrayersOn : SettingsStrings.exactPrayersOff,
            icon: DsIcons.alarm,
            value: exact ? null : SettingsStrings.exactPrayersAllow,
            onTap: exact ? null : cubit.requestExactPrayers,
          ),
        DsToggleTile(
          title: SettingsStrings.morning,
          icon: DsIcons.sunHorizon,
          value: prefs.morning,
          onChanged: (on) => cubit.setMorning(on: on),
        ),
        if (prefs.morning)
          SettingsRow(
            key: const ValueKey('morning-time'),
            title: SettingsStrings.reminderTime,
            icon: DsIcons.clock,
            value: time(prefs.morningHour, prefs.morningMinute),
            onTap: () =>
                _pickTime(context, prefs.morningHour, prefs.morningMinute, cubit.setMorningTime),
          ),
        DsToggleTile(
          title: SettingsStrings.logReminder,
          subtitle: SettingsStrings.logReminderHint,
          icon: DsIcons.notePencil,
          value: prefs.logReminder,
          onChanged: (on) => cubit.setLogReminder(on: on),
        ),
        if (prefs.logReminder)
          SettingsRow(
            key: const ValueKey('log-time'),
            title: SettingsStrings.reminderTime,
            icon: DsIcons.clock,
            value: time(prefs.logHour, prefs.logMinute),
            onTap: () =>
                _pickTime(context, prefs.logHour, prefs.logMinute, cubit.setLogReminderTime),
          ),
        DsToggleTile(
          title: SettingsStrings.windDown,
          // Follows the bedtime in "أهدافي" until a time is picked here.
          subtitle: prefs.windDownCustom ? null : SettingsStrings.windDownFromBedtime,
          icon: DsIcons.moonStars,
          value: prefs.windDown,
          onChanged: (on) => cubit.setWindDown(on: on),
        ),
        if (prefs.windDown)
          SettingsRow(
            key: const ValueKey('wind-down-time'),
            title: SettingsStrings.windDownTime,
            subtitle: SettingsStrings.ramadanShift(
              time(
                NotificationPlanner.ramadanMorningHour,
                NotificationPlanner.ramadanMorningMinute,
              ),
              time(
                NotificationPlanner.ramadanWindDownHour,
                NotificationPlanner.ramadanWindDownMinute,
              ),
            ),
            icon: DsIcons.clock,
            value: time(prefs.windDownHour, prefs.windDownMinute),
            onTap: () =>
                _pickTime(context, prefs.windDownHour, prefs.windDownMinute, cubit.setWindDownTime),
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
