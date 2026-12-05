/// Contract for local notifications (owned by the notifications feature).
///
/// Other features only talk to this interface, e.g. Today calls
/// [onDayLogged] so the 21:30 "you didn't log" reminder is cancelled.
abstract interface class NotificationScheduler {
  /// Plugin + timezone init. Call once at startup.
  Future<void> init();

  /// Ask for POST_NOTIFICATIONS (Android 13+) if not granted yet.
  Future<bool> requestPermission();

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
  Future<bool> requestPermission() async => false;
  @override
  Future<void> rescheduleAll() async {}
  @override
  Future<void> onDayLogged(DateTime date) async {}
  @override
  Future<void> cancelAll() async {}
}
