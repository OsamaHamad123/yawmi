/// System notifications of the client-hours timer.
///
/// A full-colour ongoing notification (a foreground service on Android, the
/// only way Android colours one) whose elapsed time is Android's own
/// chronometer, with stop / break buttons that work without opening the
/// app, plus hourly "still working?" checks from 2 hours on.
abstract interface class WorkTimerNotifier {
  Future<void> showRunning({required String client, required DateTime startedAt});

  /// A break: no chronometer, the checks are cancelled.
  Future<void> showPaused({required String client, required int minutes});

  /// Removes the ongoing notification and the pending checks.
  Future<void> clear();

  /// "انحفظ ١:٢٠ ساعة": the answer to the notification's stop button.
  /// [capped]: the timer ran past the 8-hour cap.
  Future<void> showSaved(int minutes, {bool capped = false});
}

class NoopWorkTimerNotifier implements WorkTimerNotifier {
  const NoopWorkTimerNotifier();

  @override
  Future<void> showRunning({required String client, required DateTime startedAt}) async {}

  @override
  Future<void> showPaused({required String client, required int minutes}) async {}

  @override
  Future<void> clear() async {}

  @override
  Future<void> showSaved(int minutes, {bool capped = false}) async {}
}
