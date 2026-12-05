import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import 'settings_cubit.dart';
import 'settings_state.dart';
import 'widgets/data_section.dart';
import 'widgets/money_section.dart';
import 'widgets/notifications_section.dart';
import 'widgets/prayer_section.dart';
import 'widgets/program_section.dart';

/// Pushed from Today (context.push), so the AppBar shows a back button.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<SettingsCubit>()..load(),
        child: const _SettingsView(),
      );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  static String _text(SettingsMessage m) => switch (m) {
        SettingsMessage.permissionGranted => SettingsStrings.permissionGranted,
        SettingsMessage.permissionDenied => SettingsStrings.permissionDenied,
        SettingsMessage.exportFailed => SettingsStrings.exportFailed,
        SettingsMessage.exportUnavailable => SettingsStrings.exportUnavailable,
        SettingsMessage.signOutFailed => SettingsStrings.signOutFailed,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(SettingsStrings.title)),
        body: BlocConsumer<SettingsCubit, SettingsState>(
          listenWhen: (a, b) => b.message != null && a.message != b.message,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(_text(state.message!))));
            context.read<SettingsCubit>().clearMessage();
          },
          builder: (context, state) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ProgramSection(programStart: state.profile.programStart),
              PrayerSection(cityId: state.profile.city),
              NotificationsSection(prefs: state.prefs),
              MoneySection(rate: state.profile.usdEgpRate),
              DataSection(exporting: state.exporting, signingOut: state.signingOut),
            ],
          ),
        ),
      );
}
