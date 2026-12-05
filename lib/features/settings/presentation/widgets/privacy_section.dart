import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../account/presentation/delete_account_sheet.dart';
import '../../../app_lock/presentation/app_lock_cubit.dart';
import '../../../backup/presentation/backup_cubit.dart';
import 'settings_group.dart';

/// "الخصوصية والأمان": app lock, JSON backup / restore, delete account.
/// Self-contained (its own cubits) so the settings page only mounts it.
class PrivacySection extends StatelessWidget {
  const PrivacySection({super.key});

  /// Hidden (not crashing) when its features aren't registered, e.g. in
  /// tests that pump the settings page without DI, or the demo build.
  static bool get available =>
      sl.isRegistered<AppLockCubit>() && sl.isRegistered<BackupCubit>();

  @override
  Widget build(BuildContext context) => !available
      ? const SizedBox.shrink()
      : MultiBlocProvider(
          providers: [
            BlocProvider.value(value: sl<AppLockCubit>()),
            BlocProvider(create: (_) => sl<BackupCubit>()),
          ],
          child: const _PrivacyRows(),
        );
}

class _PrivacyRows extends StatelessWidget {
  const _PrivacyRows();

  static String _text(BackupState s) => switch (s.message!) {
    BackupMessage.offline => SettingsStrings.backupOffline,
    BackupMessage.exportFailed => SettingsStrings.backupFailed,
    BackupMessage.badFile => SettingsStrings.restoreBadFile,
    BackupMessage.restoreFailed => SettingsStrings.restoreFailed,
    BackupMessage.restored => SettingsStrings.restored(s.restored),
  };

  Future<void> _toggleLock(BuildContext context, bool on) async {
    final ok = await context.read<AppLockCubit>().setEnabled(on: on);
    if (!ok && context.mounted) {
      showDsUndoSnackBar(context, message: SettingsStrings.appLockUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final lock = context.watch<AppLockCubit>().state;
    return BlocConsumer<BackupCubit, BackupState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, s) {
        showDsUndoSnackBar(context, message: _text(s));
        context.read<BackupCubit>().clearMessage();
      },
      builder: (context, backup) {
        final cubit = context.read<BackupCubit>();
        final idle = backup.busy == BackupBusy.none;
        Widget trailing(BackupBusy mine) => backup.busy == mine
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : DsIcon(DsIcons.caretRight, size: 16, color: ds.colors.inkMuted);
        return SettingsGroup(
          title: SettingsStrings.privacySection,
          children: [
            DsToggleTile(
              title: SettingsStrings.appLock,
              subtitle: SettingsStrings.appLockHint,
              icon: DsIcons.lock,
              value: lock.enabled,
              onChanged: (on) => unawaited(_toggleLock(context, on)),
            ),
            DsListRow(
              title: SettingsStrings.backup,
              subtitle: SettingsStrings.backupHint,
              leadingIcon: DsIcons.cloudArrowUp,
              onTap: idle ? () => unawaited(cubit.export()) : null,
              trailing: trailing(BackupBusy.exporting),
            ),
            DsListRow(
              title: SettingsStrings.restore,
              subtitle: SettingsStrings.restoreHint,
              leadingIcon: DsIcons.arrowCounterClockwise,
              onTap: idle ? () => unawaited(cubit.import()) : null,
              trailing: trailing(BackupBusy.importing),
            ),
            DsListRow(
              title: SettingsStrings.deleteAccount,
              subtitle: SettingsStrings.deleteAccountHint,
              leadingIcon: DsIcons.trash,
              onTap: () => unawaited(showDeleteAccountSheet(context)),
              trailing: DsIcon(
                DsIcons.caretRight,
                size: 16,
                color: ds.colors.inkMuted,
              ),
            ),
          ],
        );
      },
    );
  }
}
