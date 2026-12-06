import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/day_action.dart';
import '../domain/prayer_action.dart';
import 'local_notification_scheduler.dart';

/// Writes a background tap ("صلّيت ✓", "+صفحة", "رايح أنام", widget
/// buttons) straight into the Hive cache when the app isn't running, and
/// remembers it so the app can sync it on next start.
///
/// Why not enqueue into SyncQueue from the background? SyncQueue flushes
/// right away and needs a signed-in Supabase client. Starting Supabase in a
/// second isolate would refresh (rotate) the same session token the app
/// uses and could sign the user out. So the background only touches the
/// cache; [NotificationActionHandler.replayPending] re-applies these
/// (settled, so idempotent) actions through DayRepository (cache +
/// SyncQueue) before the first screen loads.
class PrayerMarkStore {
  PrayerMarkStore(this._store);

  final LocalStore _store;

  static const _settings = 'settings';
  // Kept from v2.2 (prayer marks only): old pending items still parse.
  static const _pendingKey = 'notif.pending_marks';
  // Same cache the Today repository reads (see DayLog docs).
  static const _daysBox = 'days';

  /// Background isolate: mark the prayer in the cached day + remember it.
  Future<void> markInCache(PrayerMark mark) async {
    await applyInCache(PrayerDone(mark));
  }

  /// Background isolate: settle [action] against the cached day, write it,
  /// remember it. Returns the settled action (null = nothing to do, e.g.
  /// every due prayer is already logged). [times]: for [PrayedLatest].
  Future<DayAction?> applyInCache(DayAction action, {DayPrayerTimes? times}) async {
    final key = Dates.key(action.date);
    final json = _store.get(_daysBox, key);
    final day = json == null
        ? DayLog.empty(_store.getString(LocalNotificationScheduler.userIdKey) ?? '', action.date)
        : DayLog.fromJson(json);
    final settled = action.settle(day, times: times);
    if (settled == null) return null;
    await _store.put(_daysBox, key, settled.applyTo(day).toJson());
    await _addPending(settled);
    return settled;
  }

  /// Settled actions written in the background and not synced yet, oldest
  /// first.
  List<DayAction> pending() {
    final items = _store.get(_settings, _pendingKey)?['items'];
    if (items is! List) return const [];
    return items.map(DayAction.fromJson).whereType<DayAction>().toList();
  }

  Future<void> clearPending() => _store.delete(_settings, _pendingKey);

  Future<void> _addPending(DayAction action) async {
    // Set: equal settled actions (a prayer tapped twice) sync once.
    final all = {...pending(), action};
    await _store.put(_settings, _pendingKey, {
      'items': [for (final a in all) a.toJson()],
    });
  }
}
