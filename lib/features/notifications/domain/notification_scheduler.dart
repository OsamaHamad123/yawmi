import 'notification_permission.dart';

/// Contract for local notifications (owned by the notifications feature).
///
/// Other features only talk to this interface, e.g. Today calls
/// [onDayLogged] so the 21:30 "you didn't log" reminder is cancelled, and the
/// onboarding calls [permissionStatus] / [requestPermission].
abstract interface class NotificationScheduler {
  /// Plugin + timezone init. Call once at startup.
  Future<void> init();

  /// Whether notifications can currently be shown.
  Future<NotificationPermissionStatus> permissionStatus();

  /// True once [requestPermission] ran on this install (flag in the cache).
  /// Lets the onboarding tell "never asked" from "refused".
  bool get permissionAsked;

  /// Ask for POST_NOTIFICATIONS (Android 13+). Returns true when granted.
  /// Records [permissionAsked].
  Future<bool> requestPermission();

  /// [requestPermission] only if it was never asked and isn't granted yet.
  /// Used right after the first sign-in so new installs get notifications.
  Future<bool> requestPermissionIfNeverAsked();

  /// Cancel and re-create every scheduled notification for the next days.
  Future<void> rescheduleAll();

  /// The user logged something for [date]: drop today's "log your day" nag.
  Future<void> onDayLogged(DateTime date);

  /// Remove every scheduled notification (used on sign-out).
  Future<void> cancelAll();
}

/// Placeholder used until the real implementation is registered.
class NoopNotificationScheduler implements NotificationScheduler {
  @override
  Future<void> init() async {}
  @override
  Future<NotificationPermissionStatus> permissionStatus() async =>
      NotificationPermissionStatus.unsupported;
  @override
  bool get permissionAsked => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<bool> requestPermissionIfNeverAsked() async => false;
  @override
  Future<void> rescheduleAll() async {}
  @override
  Future<void> onDayLogged(DateTime date) async {}
  @override
  Future<void> cancelAll() async {}
}
