import 'dart:async';

import 'package:flutter/widgets.dart';

import '../domain/money_plan_repository.dart';
import '../domain/receivable_reminders.dart';

/// Re-arms the receivable reminders from the cache whenever the app is
/// resumed or hidden.
///
/// Why: the notifications feature rebuilds its schedule with
/// `cancelAllPendingNotifications()` (app start, settings toggles,
/// onboarding, the daily job), which also drops these. Every in-app
/// rebuild happens while the app is in front, so re-arming on hide/resume
/// restores them without touching that scheduler. Remaining gap: the daily
/// background job while the app is closed (until the next open). A proper
/// fix is for `rescheduleAll()` to cancel only its own id ranges.
class ReceivableRemindersLifecycle {
  ReceivableRemindersLifecycle(this._repo, this._reminders);

  final MoneyPlanRepository _repo;
  final ReceivableReminders _reminders;
  AppLifecycleListener? _listener;

  void start() {
    _listener ??= AppLifecycleListener(onResume: _sync, onHide: _sync);
  }

  void _sync() => unawaited(_reminders.sync(_repo.cachedReceivables()));

  void dispose() {
    _listener?.dispose();
    _listener = null;
  }
}
