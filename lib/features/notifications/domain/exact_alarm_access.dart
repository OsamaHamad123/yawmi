/// Minute-precise timing for prayer reminders.
///
/// Android 12+ delivers an inexact alarm inside a window that grows with how
/// far ahead it is (up to an hour), so a Maghrib reminder scheduled in the
/// morning could come long after Maghrib. Exact alarms need the user-granted
/// "Alarms & reminders" access (SCHEDULE_EXACT_ALARM, off by default on 14+).
abstract interface class ExactAlarmAccess {
  /// Whether exact alarms are allowed now (always true below Android 12).
  Future<bool> canScheduleExact();

  /// Opens the system screen for the access; true if allowed afterwards.
  /// Reschedules, so the prayer reminders switch to exact at once.
  Future<bool> requestExact();
}
