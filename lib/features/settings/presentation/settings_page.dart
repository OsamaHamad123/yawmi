import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../habits/presentation/widgets/custom_habits_settings_section.dart';
import '../../onboarding/presentation/settings/targets_settings_section.dart';
import '../../ramadan/presentation/ramadan_settings_section.dart';
import 'settings_cubit.dart';
import 'settings_state.dart';
import 'sync_cubit.dart';
import 'widgets/data_section.dart';
import 'widgets/general_sections.dart';
import 'widgets/notifications_section.dart';
import 'widgets/privacy_section.dart';
import 'widgets/sign_out_button.dart';

/// Pushed from the account icon (context.push), so the AppBar shows a back
/// button.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<SettingsCubit>()..load()),
      BlocProvider(create: (_) => sl<SyncSectionCubit>()),
    ],
    child: const SettingsView(),
  );
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  static String _text(SettingsMessage m) => switch (m) {
    SettingsMessage.permissionGranted => SettingsStrings.permissionGranted,
    SettingsMessage.permissionDenied => SettingsStrings.permissionDenied,
    SettingsMessage.exportFailed => SettingsStrings.exportFailed,
    SettingsMessage.exportUnavailable => SettingsStrings.exportUnavailable,
    SettingsMessage.exportOffline => SettingsStrings.exportOffline,
    SettingsMessage.signOutFailed => SettingsStrings.signOutFailed,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Scaffold(
      appBar: AppBar(title: const Text(SettingsStrings.title)),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, state) {
          final cubit = context.read<SettingsCubit>();
          final message = state.message!;
          showDsUndoSnackBar(
            context,
            message: _text(message),
            // Offline export: one tap to try again instead of hunting the row.
            onUndo: message == SettingsMessage.exportOffline ? cubit.export : null,
            undoLabel: SettingsStrings.retry,
          );
          cubit.clearMessage();
        },
        builder: (context, state) => ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space.screen,
            ds.space.x2,
            ds.space.screen,
            ds.space.x8,
          ),
          // Order (UX audit wave B): account, goals, the day, prayer,
          // notifications, Ramadan, money, data/privacy. Sections owned by
          // other workstreams are mounted at the marked slots at merge time.
          children: [
            // الحساب
            const AccountSection(),
            // أهدافي
            const TargetsSettingsSection(),
            // اليوم
            ProgramSection(programStart: state.profile.programStart),
            // WS1 mounts here: const TodayTilesSettingsSection(),
            const CustomHabitsSettingsSection(),
            // الصلاة
            PrayerSection(cityId: state.profile.city),
            // WS5 mounts here: prayer method / location settings.
            // التنبيهات
            NotificationsSection(prefs: state.prefs),
            // رمضان
            const RamadanSettingsSection(),
            // الفلوس
            MoneySection(state: state),
            // WS2 mounts here: money category settings.
            // البيانات والخصوصية
            DataSection(exporting: state.exporting),
            const PrivacySection(),
            AppearanceSection(haptics: state.haptics),
            const AboutSection(),
            SignOutButton(signingOut: state.signingOut),
          ],
        ),
      ),
    );
  }
}
