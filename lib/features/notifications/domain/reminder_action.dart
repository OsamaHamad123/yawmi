import '../../../core/utils/dates.dart';
import 'day_action.dart';

/// Action buttons on the daily reminders (UX audit wave B). Each one logs
/// in the background, like the prayer "صلّيت ✓" (no app launch).
///
/// [name] is the Android action id, so renaming a value breaks the buttons
/// of notifications already scheduled (until the next daily rebuild).
enum ReminderAction {
  /// Wind-down: "رايح أنام" = sleep_at now, on the logical day.
  sleepNow,

  /// 21:30 nudge: "+صفحة" = one more Quran page.
  quranPage,

  /// 21:30 nudge: "صلّيت" = the latest due prayer not logged yet, on time.
  prayedLatest;

  static ReminderAction? byId(String? id) => values.asNameMap()[id];

  /// The tap at [now] as a [DayAction]. [day]: the date the notification
  /// was for, when known (the nudge's id carries it); else the logical day.
  DayAction toDayAction(DateTime now, {DateTime? day}) {
    final date = day ?? Dates.logicalDate(now);
    return switch (this) {
      ReminderAction.sleepNow => SleepAt.now(now),
      ReminderAction.quranPage => QuranPage(date),
      ReminderAction.prayedLatest => PrayedLatest(date, now),
    };
  }
}
