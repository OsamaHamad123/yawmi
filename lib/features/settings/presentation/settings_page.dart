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
          children: [
            const AccountSection(),
            const TargetsSettingsSection(),
            ProgramSection(programStart: state.profile.programStart),
            PrayerSection(cityId: state.profile.city),
            const CustomHabitsSettingsSection(),
            NotificationsSection(prefs: state.prefs),
            const RamadanSettingsSection(),
            MoneySection(state: state),
            AppearanceSection(haptics: state.haptics),
            DataSection(exporting: state.exporting),
            const PrivacySection(),
            const AboutSection(),
            SignOutButton(signingOut: state.signingOut),
          ],
        ),
      ),
    );
  }
}
