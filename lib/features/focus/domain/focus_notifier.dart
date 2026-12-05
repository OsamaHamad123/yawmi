import 'focus_session.dart';

/// System notifications of the focus timer.
///
/// No foreground service: a running session shows an ongoing notification
/// with a countdown (drawn by Android itself, so it keeps counting while
/// the app is frozen or killed) and schedules an alarm notification at the
/// end time. The count is written when the app next runs (FocusCubit).
abstract interface class FocusNotifier {
  /// Ongoing countdown + the end-of-session alarm.
  Future<void> showRunning(FocusSession session);

  /// Ongoing "paused" notification; the end alarm is cancelled.
  Future<void> showPaused(FocusSession session);

  /// The session just ended while the app was alive: replace the ongoing
  /// one with the "done" notification now (the alarm may be late).
  Future<void> showDone(FocusSession session);

  /// Removes both (cancel, or a completion noticed long after the fact).
  Future<void> clear();
}

class NoopFocusNotifier implements FocusNotifier {
  const NoopFocusNotifier();

  @override
  Future<void> showRunning(FocusSession session) async {}
  @override
  Future<void> showPaused(FocusSession session) async {}
  @override
  Future<void> showDone(FocusSession session) async {}
  @override
  Future<void> clear() async {}
}

/// Adds one session to `days.focus_sessions` of [date] through the normal
/// day write path (cache + sync queue) and returns that day's new count.
typedef FocusSessionLogger = Future<int> Function(DateTime date);

/// `days.focus_sessions` of [date] as currently cached.
typedef FocusSessionsOn = int Function(DateTime date);
