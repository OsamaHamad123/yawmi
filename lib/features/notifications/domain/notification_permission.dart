/// What the OS currently allows for our notifications.
///
/// Android can't tell "never asked" from "denied" through the plugin, so
/// [NotificationScheduler.permissionAsked] carries that part separately.
enum NotificationPermissionStatus {
  /// Notifications will be shown (granted, or Android < 13).
  granted,

  /// Blocked: not granted yet, refused, or switched off in system settings.
  denied,

  /// Not a platform we schedule on (tests, desktop dev builds).
  unsupported,
}
