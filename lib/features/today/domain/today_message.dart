import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';

/// The message cards Today can show, highest priority first.
enum TodayMessage { comeback, antiNag, milestone }

/// "At most one message a day" (UX audit wave B): picks which card shows,
/// and remembers (device-only) which one a date already showed, so
/// dismissing it doesn't make the next one pop up the same day.
abstract final class TodayMessagePolicy {
  /// LocalStore `settings` key: `{date}|{message}`.
  static const storeKey = 'today.message_day';

  /// [active]: the messages that have something to say right now.
  /// [shownToday]: what this date already showed (null = nothing yet).
  /// Once a message showed, it is the only candidate for the rest of the
  /// day (and nothing shows once it is gone).
  static TodayMessage? pick(Set<TodayMessage> active, {TodayMessage? shownToday}) {
    if (shownToday != null) return active.contains(shownToday) ? shownToday : null;
    for (final m in TodayMessage.values) {
      if (active.contains(m)) return m;
    }
    return null;
  }

  static TodayMessage? shownOn(LocalStore store, DateTime date) {
    final raw = store.getString(storeKey);
    if (raw == null) return null;
    final parts = raw.split('|');
    if (parts.length != 2 || parts.first != Dates.key(date)) return null;
    return TodayMessage.values.asNameMap()[parts.last];
  }

  static Future<void> remember(LocalStore store, DateTime date, TodayMessage m) =>
      store.setString(storeKey, '${Dates.key(date)}|${m.name}');
}
