import 'package:equatable/equatable.dart';

import '../../../core/models/money_enums.dart';
import '../../notifications/domain/notification_prefs.dart';
import '../../profile/domain/profile.dart';

/// One-shot feedback the page shows as a SnackBar, then clears.
enum SettingsMessage {
  permissionGranted,
  permissionDenied,
  exportFailed,
  exportUnavailable,

  /// The server couldn't be reached: nothing was exported (a device-only
  /// file would miss older history). The SnackBar offers a retry.
  exportOffline,
  signOutFailed,
}

class SettingsState extends Equatable {
  const SettingsState({
    required this.profile,
    required this.prefs,
    this.exporting = false,
    this.signingOut = false,
    this.message,
    this.haptics = true,
    this.limits = const {},
    this.exactPrayers,
  });

  final Profile profile;
  final NotificationPrefs prefs;
  final bool exporting;
  final bool signingOut;
  final SettingsMessage? message;

  /// Vibration on log actions (`DsHaptics.enabled`).
  final bool haptics;

  /// Monthly category limits (EGP), stored on the device.
  final Map<ExpenseCategory, double> limits;

  /// Exact alarms allowed, so prayer reminders come on the minute; null
  /// when the platform has no such switch (the row is hidden).
  final bool? exactPrayers;

  SettingsState copyWith({
    Profile? profile,
    NotificationPrefs? prefs,
    bool? exporting,
    bool? signingOut,
    SettingsMessage? message,
    bool clearMessage = false,
    bool? haptics,
    Map<ExpenseCategory, double>? limits,
    bool? exactPrayers,
  }) => SettingsState(
    profile: profile ?? this.profile,
    prefs: prefs ?? this.prefs,
    exporting: exporting ?? this.exporting,
    signingOut: signingOut ?? this.signingOut,
    message: clearMessage ? null : (message ?? this.message),
    haptics: haptics ?? this.haptics,
    limits: limits ?? this.limits,
    exactPrayers: exactPrayers ?? this.exactPrayers,
  );

  @override
  List<Object?> get props => [
    profile,
    prefs,
    exporting,
    signingOut,
    message,
    haptics,
    limits,
    exactPrayers,
  ];
}
