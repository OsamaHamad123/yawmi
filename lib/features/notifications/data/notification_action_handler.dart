import 'dart:async';

import '../../../core/storage/local_store.dart';
import '../../today/domain/day_repository.dart';
import '../background/notifications_background.dart';
import '../domain/notification_scheduler.dart';
import '../domain/prayer_action.dart';
import 'prayer_mark_store.dart';

/// App-side half of the "صلّيت ✓" button and the daily background job.
///
/// - [onBridgeMessage]: background isolates hand work here while the app
///   runs, so the UI isolate stays the only Hive writer.
/// - [replayPending]: syncs marks the background wrote while the app was
///   closed. Must run before Today's first `fetchDay`, otherwise a server
///   copy without the mark could overwrite the cache.
class NotificationActionHandler {
  NotificationActionHandler({
    required this._days,
    required this._scheduler,
    required LocalStore store,
  }) : _marks = PrayerMarkStore(store);

  final DayRepository _days;
  final NotificationScheduler _scheduler;
  final PrayerMarkStore _marks;
  final _dayUpdates = StreamController<DateTime>.broadcast();

  /// Dates whose `days` row changed from outside the UI (a notification
  /// action). Today can listen and reload that date.
  Stream<DateTime> get dayUpdates => _dayUpdates.stream;

  /// Cache + SyncQueue through the normal repository path.
  Future<void> markPrayer(PrayerMark mark) async {
    final day = _days.cachedDay(mark.date);
    await _days.saveDay(mark.applyTo(day));
    await _scheduler.onDayLogged(mark.date);
    _dayUpdates.add(mark.date);
  }

  Future<void> replayPending() async {
    final marks = _marks.pending();
    if (marks.isEmpty) return;
    for (final m in marks) {
      await markPrayer(m);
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
      default:
        return false;
    }
  }
}
