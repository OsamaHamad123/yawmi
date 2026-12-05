import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/prayer_action.dart';
import 'local_notification_scheduler.dart';

/// Writes a "صلّيت ✓" tap straight into the Hive cache when the app isn't
/// running, and remembers it so the app can sync it on next start.
///
/// Why not enqueue into SyncQueue from the background? SyncQueue flushes
/// right away and needs a signed-in Supabase client. Starting Supabase in a
/// second isolate would refresh (rotate) the same session token the app
/// uses and could sign the user out. So the background only touches the
/// cache; [NotificationActionHandler.replayPending] re-saves these days
/// through DayRepository (cache + SyncQueue) before the first screen loads.
class PrayerMarkStore {
  PrayerMarkStore(this._store);

  final LocalStore _store;

  static const _settings = 'settings';
  static const _pendingKey = 'notif.pending_marks';
  // Same cache the Today repository reads (see DayLog docs).
  static const _daysBox = 'days';

  /// Background isolate: mark the prayer in the cached day + remember it.
  Future<void> markInCache(PrayerMark mark) async {
    final key = Dates.key(mark.date);
    final json = _store.get(_daysBox, key);
    final day = json == null
        ? DayLog.empty(_store.getString(LocalNotificationScheduler.userIdKey) ?? '', mark.date)
        : DayLog.fromJson(json);
    await _store.put(_daysBox, key, mark.applyTo(day).toJson());
    await _addPending(mark);
  }

  /// Marks written in the background and not synced yet, oldest first.
  List<PrayerMark> pending() {
    final items = _store.get(_settings, _pendingKey)?['items'];
    if (items is! List) return const [];
    return items.map(PrayerMark.fromJson).whereType<PrayerMark>().toList();
  }

  Future<void> clearPending() => _store.delete(_settings, _pendingKey);

  Future<void> _addPending(PrayerMark mark) async {
    final all = {...pending(), mark}; // Set: tapping twice syncs once.
    await _store.put(_settings, _pendingKey, {
      'items': [for (final m in all) m.toJson()],
    });
  }
}
