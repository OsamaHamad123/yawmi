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

  /// The date a [logReminder] id was built from (null for other ids). The
  /// nudge's action buttons use it to log on the day the nudge was about,
  /// even when tapped the next morning.
  static DateTime? logReminderDate(int? id) {
    if (id == null || id < 30000000 || id >= 40000000) return null;
    final v = id - 30000000;
    final (y, m, d) = (2000 + v ~/ 10000, v ~/ 100 % 100, v % 100);
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }

  /// Wind-down, one per day: 4000 + day offset (4000..4006). Per day, not
  /// a daily repeat, because Ramadan days move it (see NotificationPlanner).
  static int windDown(int dayOffset) => 4000 + dayOffset;

  /// Weekly repeating Friday review.
  static const weeklyReview = 5000;

  /// Focus timer (features/focus): the ongoing countdown and the end alarm.
  /// Owned by the focus feature, not by the daily plan.
  static const focusRunning = 6000;
  static const focusDone = 6001;

  /// Client-hours timer (features/work_hours), 6100..6119: the ongoing
  /// "working on X" notification, the hourly "still working?" check of
  /// hour h (6100 + h), and the "saved" answer to its stop button.
  static const workRunning = 6100;
  static int workCheck(int hour) => workRunning + hour;
  static const workSaved = 6110;
  static bool isWork(int id) => id >= workRunning && id < workRunning + 20;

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
  static bool isRamadan(int id) => id >= ramadanFirst && id < ramadanFirst + 100;

  /// The main task's "إمتى؟" reminder: 9000 + day offset (9000..9006).
  static int mainTask(int dayOffset) => 9000 + dayOffset;

  /// Pending notifications the daily rebuild ([NotificationScheduler.rescheduleAll])
  /// must leave alone: other features own them and the plan does not
  /// recreate them (a running focus session, receivable reminders).
  static bool keepOnReschedule(int id) =>
      id == focusRunning || id == focusDone || isWork(id) || isReceivable(id);
}
