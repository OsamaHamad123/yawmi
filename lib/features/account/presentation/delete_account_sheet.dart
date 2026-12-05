import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import 'delete_account_cubit.dart';

/// Opens the "delete my account" sheet. The danger button only wakes up
/// once the user typed the confirmation word: a typed word is a much
/// stronger "yes" than a second tap on a dialog.
Future<void> showDeleteAccountSheet(BuildContext context) => showDsSheet<void>(
  context: context,
  title: SettingsStrings.deleteAccountTitle,
  // Closed only by its buttons: a swipe must not hide a running delete.
  isDismissible: false,
  enableDrag: false,
  builder: (_) => BlocProvider(
    create: (_) => sl<DeleteAccountCubit>(),
    child: const DeleteAccountForm(),
  ),
);

class DeleteAccountForm extends StatefulWidget {
  const DeleteAccountForm({super.key});

  /// Exact match after trimming (no case in Arabic).
  static bool confirmed(String typed) =>
      typed.trim() == SettingsStrings.deleteAccountConfirmWord;

  @override
  State<DeleteAccountForm> createState() => _DeleteAccountFormState();
}

class _DeleteAccountFormState extends State<DeleteAccountForm> {
  final _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocConsumer<DeleteAccountCubit, DeleteAccountStatus>(
      listener: (context, status) {
        // Signed out now: the router swaps to sign-in; close the sheet.
        if (status == DeleteAccountStatus.deleted) {
          Navigator.of(context).maybePop();
        }
      },
      builder: (context, status) {
        final busy = status == DeleteAccountStatus.deleting;
        final error = switch (status) {
          DeleteAccountStatus.offline => SettingsStrings.deleteAccountOffline,
          DeleteAccountStatus.failed => SettingsStrings.deleteAccountFailed,
          _ => null,
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(SettingsStrings.deleteAccountBody, style: ds.type.body),
            SizedBox(height: ds.space.x4),
            TextField(
              controller: _typed,
              enabled: !busy,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: SettingsStrings.deleteAccountTypeHint,
              ),
            ),
            if (error != null) ...[
              SizedBox(height: ds.space.x2),
              Text(
                error,
                style: ds.type.caption.copyWith(color: ds.colors.error),
              ),
            ],
            SizedBox(height: ds.space.x5),
            DsButton(
              label: SettingsStrings.deleteAccountConfirm,
              icon: DsIcons.trash,
              variant: DsButtonVariant.danger,
              expand: true,
              loading: busy,
              onPressed: DeleteAccountForm.confirmed(_typed.text) && !busy
                  ? context.read<DeleteAccountCubit>().delete
                  : null,
            ),
            SizedBox(height: ds.space.x2),
            DsButton(
              label: SettingsStrings.stay,
              variant: DsButtonVariant.ghost,
              expand: true,
              onPressed: busy ? null : () => Navigator.of(context).maybePop(),
            ),
          ],
        );
      },
    );
  }
}
