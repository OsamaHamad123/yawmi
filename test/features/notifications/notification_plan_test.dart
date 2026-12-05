import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';
import 'package:yawmi/features/notifications/domain/notification_plan.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';
import 'package:yawmi/features/notifications/domain/prayer_action.dart';

/// Fixed, easy-to-read prayer times for any day.
DayPrayerTimes _times(DateTime day) {
  DateTime at(int h, int m) => DateTime(day.year, day.month, day.day, h, m);
  return DayPrayerTimes(day, {
    Prayer.fajr: at(5, 4),
    Prayer.dhuhr: at(11, 47),
    Prayer.asr: at(14, 36),
    Prayer.maghrib: at(16, 58),
    Prayer.isha: at(18, 20),
  });
}

List<PlannedNotification> _plan({
  required DateTime now,
  NotificationPrefs prefs = NotificationPrefs.defaults,
  bool Function(DateTime)? isUntouched,
  int? openTasks,
}) =>
    NotificationPlanner.plan(NotificationPlanInput(
      now: now,
      prefs: prefs,
      prayerTimes: _times,
      isUntouched: isUntouched ?? (_) => true,
      openTasksToday: openTasks,
    ));

void main() {
  // Saturday 2026-12-05, 13:00 (between Dhuhr and Asr).
  final now = DateTime(2026, 12, 5, 13);

  test('only future times, 7 days of prayers, unique ids', () {
    final plan = _plan(now: now);
    expect(plan.every((n) => n.at.isAfter(now)), isTrue);
    expect(plan.map((n) => n.id).toSet().length, plan.length);

    final prayers = plan.where((n) => n.channel == NotificationChannelKind.prayers).toList();
    // Today: asr, maghrib, isha; then 6 full days.
    expect(prayers.length, 3 + 6 * 5);
    expect(prayers.first.prayerMark, PrayerMark(DateTime(2026, 12, 5), Prayer.asr));
    expect(prayers.last.prayerMark, PrayerMark(DateTime(2026, 12, 11), Prayer.isha));
  });

  test('days are consecutive calendar dates', () {
    final fajrs = _plan(now: now)
        .where((n) => n.prayerMark?.prayer == Prayer.fajr)
        .map((n) => n.prayerMark!.date)
        .toList();
    expect(fajrs, [for (var d = 6; d <= 11; d++) DateTime(2026, 12, d)]);
  });

  test('prayer copy: title, next prayer in body, action payload', () {
    final plan = _plan(now: now);
    final asr = plan.firstWhere((n) => n.id == NotificationIds.prayer(0, Prayer.asr));
    expect(asr.title, 'العصر أذّن');
    expect(asr.body, '٢:٣٦ · المغرب ٤:٥٨');
    expect(PrayerAction.parse(asr.payload), asr.prayerMark);

    // After Isha the next prayer is tomorrow's Fajr.
    final isha = plan.firstWhere((n) => n.id == NotificationIds.prayer(0, Prayer.isha));
    expect(isha.body, '٦:٢٠ · الفجر ٥:٠٤');
  });

  test('disabled prayers and reminders are skipped', () {
    final prefs = NotificationPrefs.defaults
        .withPrayer(Prayer.maghrib, on: false)
        .copyWith(morning: false, logReminder: false, windDown: false, weeklyReview: false);
    final plan = _plan(now: now, prefs: prefs);
    expect(plan.every((n) => n.channel == NotificationChannelKind.prayers), isTrue);
    expect(plan.any((n) => n.prayerMark?.prayer == Prayer.maghrib), isFalse);
  });

  test('morning: count today, generic later; skipped once past 07:30', () {
    final early = DateTime(2026, 12, 5, 6);
    final plan = _plan(now: early, openTasks: 3);
    final today = plan.firstWhere((n) => n.id == NotificationIds.morning(0));
    final tomorrow = plan.firstWhere((n) => n.id == NotificationIds.morning(1));
    expect(today.body, contains('٣'));
    expect(tomorrow.body, isNot(contains('٣')));

    final noCount = _plan(now: early);
    expect(noCount.firstWhere((n) => n.id == NotificationIds.morning(0)).body,
        tomorrow.body);

    expect(_plan(now: now).any((n) => n.id == NotificationIds.morning(0)), isFalse);
  });

  test('21:30 nag today only when the day is untouched', () {
    final touched = _plan(now: now, isUntouched: (_) => false);
    expect(touched.any((n) => n.id == NotificationIds.logReminder(DateTime(2026, 12, 5))), isFalse);
    expect(touched.any((n) => n.id == NotificationIds.logReminder(DateTime(2026, 12, 6))), isTrue);

    final untouched = _plan(now: now);
    final nag = untouched.firstWhere((n) => n.id == NotificationIds.logReminder(DateTime(2026, 12, 5)));
    expect(nag.at, DateTime(2026, 12, 5, 21, 30));
  });

  test('wind-down repeats daily, rolls to tomorrow once passed', () {
    final today = _plan(now: now).firstWhere((n) => n.id == NotificationIds.windDown);
    expect(today.at, DateTime(2026, 12, 5, 22));
    expect(today.repeat, NotificationRepeat.daily);

    final late = _plan(now: DateTime(2026, 12, 5, 22, 30))
        .firstWhere((n) => n.id == NotificationIds.windDown);
    expect(late.at, DateTime(2026, 12, 6, 22));
  });

  test('weekly review is the next Friday 10:00', () {
    final review = _plan(now: now).firstWhere((n) => n.id == NotificationIds.weeklyReview);
    expect(review.at, DateTime(2026, 12, 11, 10));
    expect(review.repeat, NotificationRepeat.weekly);

    // Friday after 10:00 → next week's Friday.
    final fri = _plan(now: DateTime(2026, 12, 11, 11))
        .firstWhere((n) => n.id == NotificationIds.weeklyReview);
    expect(fri.at, DateTime(2026, 12, 18, 10));
  });

  test('month boundary keeps calendar dates', () {
    final plan = _plan(now: DateTime(2026, 12, 29, 23));
    final dates = plan
        .where((n) => n.prayerMark?.prayer == Prayer.dhuhr)
        .map((n) => n.prayerMark!.date)
        .toList();
    expect(dates.first, DateTime(2026, 12, 30));
    expect(dates.last, DateTime(2027, 1, 4));
  });
}
