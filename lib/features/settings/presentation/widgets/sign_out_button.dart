import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../settings_cubit.dart';
import '../sync_cubit.dart';

/// Sign-out: first try to send everything, then confirm, naming how many
/// writes would stay behind on this device (UX §4.9).
class SignOutButton extends StatefulWidget {
  const SignOutButton({super.key, required this.signingOut});

  final bool signingOut;

  @override
  State<SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<SignOutButton> {
  bool _checking = false;

  Future<void> _start() async {
    final settings = context.read<SettingsCubit>();
    final sync = context.read<SyncSectionCubit>();
    setState(() => _checking = true);
    final unsent = await sync.flushBeforeSignOut();
    if (!mounted) return;
    setState(() => _checking = false);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(SettingsStrings.signOutConfirmTitle),
        content: Text(
          unsent > 0
              ? SettingsStrings.signOutPendingBody(unsent)
              : SettingsStrings.signOutConfirmBody,
        ),
        actions: [
          DsButton(
            label: SettingsStrings.stay,
            variant: DsButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          DsButton(
            label: SettingsStrings.signOutConfirm,
            variant: DsButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok ?? false) await settings.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final busy = _checking || widget.signingOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsButton(
          label: SettingsStrings.signOut,
          icon: DsIcons.signOut,
          variant: DsButtonVariant.secondary,
          expand: true,
          loading: busy,
          semanticLabel: _checking ? SettingsStrings.signOutChecking : null,
          onPressed: _start,
        ),
        if (_checking)
          Padding(
            padding: EdgeInsets.only(top: context.ds.space.x2),
            child: Text(
              SettingsStrings.signOutChecking,
              textAlign: TextAlign.center,
              style: context.ds.type.caption.copyWith(color: context.ds.colors.inkMuted),
            ),
          ),
      ],
    );
  }
}
