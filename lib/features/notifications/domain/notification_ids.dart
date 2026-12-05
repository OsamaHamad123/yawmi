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

  /// Money receivable reminders (J5), owned by the money feature
  /// (`LocalReceivableReminders`): 7000..7099, one slot per open
  /// receivable. The money feature cancels and re-arms only this range.
  static const receivableFirst = 7000;
  static const receivableSlots = 100;
  static int receivable(int slot) => receivableFirst + slot;
  static bool isReceivable(int id) =>
      id >= receivableFirst && id < receivableFirst + receivableSlots;

  /// Ramadan suhoor reminder (F4): 8000 + day offset (8000..8006, the
  /// range 8000..8099 is reserved for Ramadan). Part of the daily plan, so
  /// NOT in [keepOnReschedule]: the rebuild drops and recreates them.
  static const ramadanFirst = 8000;
  static int suhoor(int dayOffset) => ramadanFirst + dayOffset;

  /// Pending notifications the daily rebuild ([NotificationScheduler.rescheduleAll])
  /// must leave alone: other features own them and the plan does not
  /// recreate them (a running focus session, receivable reminders).
  static bool keepOnReschedule(int id) =>
      id == focusRunning || id == focusDone || isReceivable(id);
}
