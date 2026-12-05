import 'package:equatable/equatable.dart';

import '../../notifications/domain/notification_prefs.dart';
import '../../profile/domain/profile.dart';

/// One-shot feedback the page shows as a SnackBar, then clears.
enum SettingsMessage {
  permissionGranted,
  permissionDenied,
  exportFailed,
  exportUnavailable,
  signOutFailed,
}

class SettingsState extends Equatable {
  const SettingsState({
    required this.profile,
    required this.prefs,
    this.exporting = false,
    this.signingOut = false,
    this.message,
  });

  final Profile profile;
  final NotificationPrefs prefs;
  final bool exporting;
  final bool signingOut;
  final SettingsMessage? message;

  SettingsState copyWith({
    Profile? profile,
    NotificationPrefs? prefs,
    bool? exporting,
    bool? signingOut,
    SettingsMessage? message,
    bool clearMessage = false,
  }) =>
      SettingsState(
        profile: profile ?? this.profile,
        prefs: prefs ?? this.prefs,
        exporting: exporting ?? this.exporting,
        signingOut: signingOut ?? this.signingOut,
        message: clearMessage ? null : (message ?? this.message),
      );

  @override
  List<Object?> get props => [profile, prefs, exporting, signingOut, message];
}
