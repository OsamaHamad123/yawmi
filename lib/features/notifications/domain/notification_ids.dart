import '../../../core/prayer/prayer_times_service.dart';

/// Stable id ranges per notification type, so one type can be cancelled
/// without touching the others (ids must fit in a 32-bit int on Android).
abstract final class NotificationIds {
  /// 1000 + day offset * 10 + prayer index → 1000..1064.
  static int prayer(int dayOffset, Prayer p) => 1000 + dayOffset * 10 + p.index;

  /// 2000..2006: one 07:30 one-shot per day (body carries that day's count).
  static int morning(int dayOffset) => 2000 + dayOffset;

  /// 21:30 nag keyed by the calendar DATE (not an offset), so
  /// `onDayLogged(date)` can cancel exactly that day without knowing when
  /// the schedule was built. 2026-12-05 → 30261205.
  static int logReminder(DateTime date) =>
      30000000 + (date.year % 100) * 10000 + date.month * 100 + date.day;

  /// Daily repeating wind-down.
  static const windDown = 4000;

  /// Weekly repeating Friday review.
  static const weeklyReview = 5000;

  /// Focus timer (features/focus): the ongoing countdown and the end alarm.
  /// Owned by the focus feature, not by the daily plan.
  static const focusRunning = 6000;
  static const focusDone = 6001;

  /// Pending notifications the daily rebuild ([NotificationScheduler.rescheduleAll])
  /// must leave alone: they are not part of the plan it recreates.
  static bool keepOnReschedule(int id) => id == focusRunning || id == focusDone;
}
