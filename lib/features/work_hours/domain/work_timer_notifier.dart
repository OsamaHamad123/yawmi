/// System notifications of the client-hours timer.
///
/// Like the focus timer, no foreground service: an ongoing notification
/// whose elapsed time is Android's own chronometer (right even when the
/// app is frozen or killed), with a "stop" button that works without
/// opening the app, plus one "still working?" check two hours in.
abstract interface class WorkTimerNotifier {
  Future<void> showRunning({required String client, required DateTime startedAt});

  /// Removes the ongoing notification and the pending check.
  Future<void> clear();

  /// "انحفظ ١:٢٠ ساعة": the answer to the notification's stop button.
  Future<void> showSaved(int minutes);
}

class NoopWorkTimerNotifier implements WorkTimerNotifier {
  const NoopWorkTimerNotifier();

  @override
  Future<void> showRunning({required String client, required DateTime startedAt}) async {}

  @override
  Future<void> clear() async {}

  @override
  Future<void> showSaved(int minutes) async {}
}
