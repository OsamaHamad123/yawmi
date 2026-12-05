import 'package:equatable/equatable.dart';

import '../../../core/l10n/notifications_strings.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'notification_ids.dart';
import 'notification_prefs.dart';
import 'prayer_action.dart';

enum NotificationChannelKind { prayers, reminders }

enum NotificationRepeat { none, daily, weekly }

/// One notification to schedule. Pure data: the plugin layer turns it into
/// a `zonedSchedule` call, so all the "what and when" logic is testable.
class PlannedNotification extends Equatable {
  const PlannedNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.channel,
    this.repeat = NotificationRepeat.none,
    this.payload,
    this.prayerMark,
  });

  final int id;

  /// Local time (first occurrence for repeating ones).
  final DateTime at;
  final String title;
  final String body;
  final NotificationChannelKind channel;
  final NotificationRepeat repeat;
  final String? payload;

  /// Set on prayer notifications: they carry the "صلّيت ✓" action.
  final PrayerMark? prayerMark;

  @override
  List<Object?> get props => [id, at, title, body, channel, repeat, payload, prayerMark];
}

/// Everything the planner reads, so it can run in the app or in a background
/// isolate (where only the Hive cache is available) with the same result.
class NotificationPlanInput {
  const NotificationPlanInput({
    required this.now,
    required this.prefs,
    required this.prayerTimes,
    required this.isUntouched,
    this.openTasksToday,
    this.daysAhead = defaultDaysAhead,
  });

  /// Today + the next 6 days. The daily background job keeps it rolling.
  static const defaultDaysAhead = 7;

  final DateTime now;
  final NotificationPrefs prefs;
  final DayPrayerTimes Function(DateTime day) prayerTimes;

  /// Whether nothing was logged yet for a day (drives the 21:30 nag).
  final bool Function(DateTime day) isUntouched;

  /// Open tasks this week, when known (null in the background isolate).
  final int? openTasksToday;
  final int daysAhead;
}

/// Builds the full schedule. Only future times are returned.
abstract final class NotificationPlanner {
  static const morningHour = 7, morningMinute = 30;
  static const logHour = 21, logMinute = 30;
  static const reviewHour = 10;

  static List<PlannedNotification> plan(NotificationPlanInput input) {
    final now = input.now;
    final today = Dates.dateOnly(now);
    final prefs = input.prefs;
    final out = <PlannedNotification>[];

    for (var offset = 0; offset < input.daysAhead; offset++) {
      // DateTime(y, m, d + n), not add(Duration(days: n)): Egypt has DST, and
      // a 24h step from local midnight lands on 23:00 of the same day.
      final day = DateTime(today.year, today.month, today.day + offset);
      out.addAll(_prayers(input, day, offset));
      if (prefs.morning) {
        final at = DateTime(day.year, day.month, day.day, morningHour, morningMinute);
        if (at.isAfter(now)) {
          // Only today's count is trustworthy; later days get a generic body
          // and are rebuilt by the next reschedule anyway.
          final open = offset == 0 ? input.openTasksToday : null;
          out.add(PlannedNotification(
            id: NotificationIds.morning(offset),
            at: at,
            title: NotificationsStrings.morningTitle,
            body: open == null
                ? NotificationsStrings.morningBodyGeneric
                : NotificationsStrings.morningBody(open),
            channel: NotificationChannelKind.reminders,
          ));
        }
      }
      if (prefs.logReminder) {
        final at = DateTime(day.year, day.month, day.day, logHour, logMinute);
        if (at.isAfter(now) && (offset > 0 || input.isUntouched(day))) {
          out.add(PlannedNotification(
            id: NotificationIds.logReminder(day),
            at: at,
            title: NotificationsStrings.logTitle,
            body: NotificationsStrings.logBody,
            channel: NotificationChannelKind.reminders,
          ));
        }
      }
    }

    if (prefs.windDown) {
      var at = DateTime(today.year, today.month, today.day, prefs.windDownHour,
          prefs.windDownMinute);
      if (!at.isAfter(now)) {
        at = DateTime(today.year, today.month, today.day + 1, prefs.windDownHour,
            prefs.windDownMinute);
      }
      out.add(PlannedNotification(
        id: NotificationIds.windDown,
        at: at,
        title: NotificationsStrings.windDownTitle,
        body: NotificationsStrings.windDownBody,
        channel: NotificationChannelKind.reminders,
        repeat: NotificationRepeat.daily,
      ));
    }

    if (prefs.weeklyReview) {
      var d = 0;
      DateTime at() => DateTime(today.year, today.month, today.day + d, reviewHour);
      while (at().weekday != DateTime.friday || !at().isAfter(now)) {
        d++;
      }
      out.add(PlannedNotification(
        id: NotificationIds.weeklyReview,
        at: at(),
        title: NotificationsStrings.weeklyReviewTitle,
        body: NotificationsStrings.weeklyReviewBody,
        channel: NotificationChannelKind.reminders,
        repeat: NotificationRepeat.weekly,
      ));
    }
    return out;
  }

  static Iterable<PlannedNotification> _prayers(
    NotificationPlanInput input,
    DateTime day,
    int offset,
  ) sync* {
    final times = input.prayerTimes(day);
    DayPrayerTimes? tomorrow;
    for (final p in Prayer.values) {
      if (!input.prefs.prayerOn(p)) continue;
      final at = times[p];
      if (!at.isAfter(input.now)) continue;

      // Body shows the next prayer; after Isha that's tomorrow's Fajr.
      final Prayer next;
      final DateTime nextAt;
      if (p == Prayer.isha) {
        tomorrow ??= input.prayerTimes(DateTime(day.year, day.month, day.day + 1));
        next = Prayer.fajr;
        nextAt = tomorrow[Prayer.fajr];
      } else {
        next = Prayer.values[p.index + 1];
        nextAt = times[next];
      }

      final mark = PrayerMark(day, p);
      yield PlannedNotification(
        id: NotificationIds.prayer(offset, p),
        at: at,
        title: NotificationsStrings.prayerTitle(prayerName(p)),
        body: NotificationsStrings.prayerBody(
          NotificationsStrings.clock(at),
          prayerName(next),
          NotificationsStrings.clock(nextAt),
        ),
        channel: NotificationChannelKind.prayers,
        payload: PrayerAction.payload(mark),
        prayerMark: mark,
      );
    }
  }

  static String prayerName(Prayer p) => switch (p) {
        Prayer.fajr => NotificationsStrings.fajr,
        Prayer.dhuhr => NotificationsStrings.dhuhr,
        Prayer.asr => NotificationsStrings.asr,
        Prayer.maghrib => NotificationsStrings.maghrib,
        Prayer.isha => NotificationsStrings.isha,
      };
}
