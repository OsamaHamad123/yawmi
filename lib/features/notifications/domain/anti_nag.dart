import '../../../core/utils/dates.dart';
import 'notification_plan.dart';
import 'notification_prefs.dart';

/// Daily reminders the anti-nag rule (02-features L5) watches. Prayers
/// are left out (you pray without opening the app) and so is the weekly
/// review (not daily).
enum NagKind { morning, evening, windDown }

/// What is remembered per kind (device-only).
class NagRecord {
  const NagRecord({this.answered = const {}, this.since});

  /// Dates (`yyyy-MM-dd`) whose reminder was answered by opening the app
  /// inside its window. Only the last few are kept.
  final Set<String> answered;

  /// First date that counts: tracking start, or when the user last said
  /// "keep it" / turned it back on. Older days are never held against it.
  final String? since;
}

/// L5 "anti-nag": a reminder ignored [threshold] days in a row earns a
/// gentle "نخففه؟" (turn it off / move it / keep it).
///
/// "Ignored" can't be observed directly (Android doesn't report a swipe
/// away), so a day's reminder counts as *answered* when either
/// * the app was opened inside the reminder's window (07:30–12:00,
///   21:30–05:00, wind-down + 3 h), which a tap on it also does, or
/// * what it asks for got done anyway: the evening ritual for 21:30, a
///   logged bedtime for wind-down.
/// Days are only judged once their window has closed.
abstract final class AntiNag {
  static const threshold = 5;

  /// How long after a reminder an app open still counts as "seen it".
  static const _windowAfter = {
    NagKind.morning: Duration(hours: 4, minutes: 30), // 07:30 → 12:00
    NagKind.evening: Duration(hours: 7, minutes: 30), // 21:30 → 05:00
    NagKind.windDown: Duration(hours: 3),
  };

  static bool enabled(NagKind k, NotificationPrefs p) => switch (k) {
    NagKind.morning => p.morning,
    NagKind.evening => p.logReminder,
    NagKind.windDown => p.windDown,
  };

  static NotificationPrefs disable(NagKind k, NotificationPrefs p) => switch (k) {
    NagKind.morning => p.copyWith(morning: false),
    NagKind.evening => p.copyWith(logReminder: false),
    NagKind.windDown => p.copyWith(windDown: false),
  };

  /// When [day]'s reminder of kind [k] fires.
  static DateTime start(NagKind k, DateTime day, NotificationPrefs p) => switch (k) {
    NagKind.morning => DateTime(
      day.year,
      day.month,
      day.day,
      NotificationPlanner.morningHour,
      NotificationPlanner.morningMinute,
    ),
    NagKind.evening => DateTime(
      day.year,
      day.month,
      day.day,
      NotificationPlanner.logHour,
      NotificationPlanner.logMinute,
    ),
    NagKind.windDown => DateTime(day.year, day.month, day.day, p.windDownHour, p.windDownMinute),
  };

  static DateTime end(NagKind k, DateTime day, NotificationPrefs p) =>
      start(k, day, p).add(_windowAfter[k]!);

  /// The date whose reminder an app open at [now] answers, if any.
  static DateTime? answeredBy(NagKind k, DateTime now, NotificationPrefs p) {
    final today = Dates.dateOnly(now);
    for (final d in [today, Dates.addDays(today, -1)]) {
      if (!now.isBefore(start(k, d, p)) && now.isBefore(end(k, d, p))) return d;
    }
    return null;
  }

  /// Consecutive ignored days, newest closed window backwards, capped at
  /// [threshold]. [doneAnyway]: the thing the reminder asks for was done.
  static int ignoredStreak({
    required NagKind kind,
    required NagRecord record,
    required DateTime now,
    required NotificationPrefs prefs,
    bool Function(DateTime day)? doneAnyway,
  }) {
    final since = record.since;
    if (since == null) return 0;
    var day = Dates.dateOnly(now);
    // The newest day whose window is over.
    while (end(kind, day, prefs).isAfter(now)) {
      day = Dates.addDays(day, -1);
    }
    var count = 0;
    while (count < threshold && Dates.key(day).compareTo(since) >= 0) {
      final answered = record.answered.contains(Dates.key(day)) || (doneAnyway?.call(day) ?? false);
      if (answered) break;
      count++;
      day = Dates.addDays(day, -1);
    }
    return count;
  }
}
