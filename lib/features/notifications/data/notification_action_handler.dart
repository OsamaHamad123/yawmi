import 'dart:async';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../today/domain/day_repository.dart';
import '../../work_hours/background/work_timer_background.dart';
import '../background/notifications_background.dart';
import '../domain/day_action.dart';
import '../domain/notification_scheduler.dart';
import '../domain/prayer_action.dart';
import 'prayer_mark_store.dart';

/// App-side half of the background buttons (notification actions, home
/// widget) and of the daily background job.
///
/// - [onBridgeMessage]: background isolates hand work here while the app
///   runs, so the UI isolate stays the only Hive writer.
/// - [replayPending]: syncs what the background wrote while the app was
///   closed. Must run before Today's first `fetchDay`, otherwise a server
///   copy without the change could overwrite the cache.
class NotificationActionHandler {
  NotificationActionHandler({
    required this._days,
    required this._scheduler,
    required LocalStore store,
    this._prayerTimes,
    this._onWorkAction,
  }) : _marks = PrayerMarkStore(store);

  /// The work timer's notification buttons, while the app runs: the action
  /// id (`LocalWorkTimerNotifier.actionIds`) and when it was pressed.
  final Future<void> Function(String id, DateTime at)? _onWorkAction;

  final DayRepository _days;
  final NotificationScheduler _scheduler;
  final PrayerMarkStore _marks;

  /// Prayer times of a date (for "صلّيت" on the 21:30 nudge).
  final DayPrayerTimes? Function(DateTime day)? _prayerTimes;
  final _dayUpdates = StreamController<DateTime>.broadcast();

  /// Dates whose `days` row changed from outside the UI (a notification
  /// action). Today can listen and reload that date.
  Stream<DateTime> get dayUpdates => _dayUpdates.stream;

  /// Cache + SyncQueue through the normal repository path.
  Future<void> markPrayer(PrayerMark mark) => apply(PrayerDone(mark));

  /// Settles [action] against the cached day and saves it. Returns the
  /// settled action, or null when there was nothing to do.
  Future<DayAction?> apply(DayAction action) async {
    final day = _days.cachedDay(action.date);
    final settled = action.settle(day, times: _times(action));
    if (settled == null) return null;
    await _days.saveDay(settled.applyTo(day));
    await _scheduler.onDayLogged(settled.date);
    _dayUpdates.add(settled.date);
    return settled;
  }

  DayPrayerTimes? _times(DayAction action) {
    if (action is! PrayedLatest) return null;
    try {
      return _prayerTimes?.call(action.date);
    } catch (_) {
      return null;
    }
  }

  Future<void> replayPending() async {
    final actions = _marks.pending();
    if (actions.isEmpty) return;
    for (final a in actions) {
      await apply(a); // Settled, so re-applying is idempotent.
    }
    await _marks.clearPending();
  }

  Future<bool> onBridgeMessage(Map<String, Object?> message) async {
    switch (message[NotificationMessages.type]) {
      case NotificationMessages.reschedule:
        await _scheduler.rescheduleAll();
        return true;
      case NotificationMessages.prayerDone:
        final mark = PrayerMark.fromJson(message[NotificationMessages.mark]);
        if (mark == null) return true; // Malformed: nothing to retry.
        await markPrayer(mark);
        return true;
      case NotificationMessages.dayAction:
        final action = DayAction.fromJson(message[NotificationMessages.action]);
        if (action == null) return true; // Malformed: nothing to retry.
        await apply(action);
        return true;
      case WorkTimerMessages.action:
        final run = _onWorkAction;
        final id = message[WorkTimerMessages.id];
        if (run == null || id is! String) return false;
        final at = DateTime.tryParse('${message[WorkTimerMessages.at]}')?.toLocal();
        await run(id, at ?? DateTime.now());
        return true;
      default:
        return false;
    }
  }
}
