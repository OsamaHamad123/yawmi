import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';

/// Shows the "undo toast": short message + "تراجع".
///
/// 4 s normally, 10 s when TalkBack / accessible navigation is on (UX §9.3)
/// so nobody loses the chance to undo. Replaces any visible snackbar.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showDsUndoSnackBar(
  BuildContext context, {
  required String message,
  VoidCallback? onUndo,
  String undoLabel = DsStrings.undo,
}) {
  final a11y = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: a11y ? 10 : 4),
      // Since Flutter 3.29 a SnackBar with an action defaults to
      // persist: true (stays until tapped), which left "تراجع" on screen
      // across tabs. The undo window is meant to close by itself.
      persist: false,
      action: onUndo == null
          ? null
          : SnackBarAction(label: undoLabel, onPressed: onUndo),
    ),
  );
}
