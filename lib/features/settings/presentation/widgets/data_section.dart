import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../settings_cubit.dart';

/// Export + sign out.
class DataSection extends StatelessWidget {
  const DataSection({super.key, required this.exporting, required this.signingOut});

  final bool exporting;
  final bool signingOut;

  Future<void> _confirmSignOut(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(SettingsStrings.signOutConfirmTitle),
        content: const Text(SettingsStrings.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(SettingsStrings.signOut),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SectionCard(
      title: SettingsStrings.dataSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.tonalIcon(
            onPressed: exporting ? null : context.read<SettingsCubit>().export,
            icon: exporting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
            label: const Text(SettingsStrings.exportCsv),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: signingOut ? null : () => _confirmSignOut(context),
            icon: const Icon(Icons.logout),
            label: const Text(SettingsStrings.signOut),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}
