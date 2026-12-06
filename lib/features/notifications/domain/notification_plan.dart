import 'package:equatable/equatable.dart';

import '../../../core/l10n/notifications_strings.dart';
import '../../../core/l10n/ramadan_strings.dart';
import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../today/domain/now_suggestion.dart';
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
    required this.dayLog,
    this.shutdownDone = _never,
    this.targets = const TodayTargets(),
    this.openTasksToday,
    this.daysAhead = defaultDaysAhead,
    this.isRamadan = _never,
    this.suhoorBefore,
  });

  static bool _never(DateTime _) => false;

  /// Today + the next 6 days. The daily background job keeps it rolling.
  static const defaultDaysAhead = 7;

  final DateTime now;
  final NotificationPrefs prefs;
  final DayPrayerTimes Function(DateTime day) prayerTimes;

  /// The cached `days` row of a date (null = nothing cached). Drives the
  /// 21:30 nudge (what is missing) and the 07:30 brief (main task).
  final DayLog? Function(DateTime day) dayLog;

  /// Whether the evening ritual of a (logical) date is done or skipped.
  final bool Function(DateTime day) shutdownDone;

  /// Gym days + sleep target (the 07:30 brief).
  final TodayTargets targets;

  /// Open tasks this week, when known (null in the background isolate).
  /// Only used by the brief when no main task is set.
  final int? openTasksToday;
  final int daysAhead;

  /// Ramadan mode on for a date (F4): Maghrib is announced as iftar.
  final bool Function(DateTime day) isRamadan;

  /// Suhoor reminder this long before Fajr on Ramadan days; null = off.
  final Duration? suhoorBefore;
}

/// Builds the full schedule. Only future times are returned.
abstract final class NotificationPlanner {
  static const morningHour = 7, morningMinute = 30;
  static const logHour = 21, logMinute = 30;
  static const reviewHour = 10;

  /// Deep links carried by reminder payloads (opened on tap, see
  /// LocalNotificationScheduler): the evening one opens the ritual.
  static const eveningPayload = 'daab://log/shutdown';
  static const morningPayload = 'daab://today';

  static List<PlannedNotification> plan(NotificationPlanInput input) {
    final now = input.now;
    final today = Dates.dateOnly(now);
    final prefs = input.prefs;
    final out = <PlannedNotification>[];

    for (var offset = 0; offset < input.daysAhead; offset++) {
      // DateTime(y, m, d + n), not add(Duration(days: n)): Egypt has DST, and
      // a 24h step from local midnight lands on 23:00 of the same day.
      final day = DateTime(today.year, today.month, today.day + offset);
      if (suhoor(input, day, offset) case final n?) out.add(n);
      out.addAll(_prayers(input, day, offset));
      if (morning(input, day, offset) case final n?) out.add(n);
      if (evening(input, day, offset) case final n?) out.add(n);
    }

    if (prefs.windDown) {
      var at = DateTime(
        today.year,
        today.month,
        today.day,
        prefs.windDownHour,
        prefs.windDownMinute,
      );
      if (!at.isAfter(now)) {
        at = DateTime(
          today.year,
          today.month,
          today.day + 1,
          prefs.windDownHour,
          prefs.windDownMinute,
        );
      }
      out.add(
        PlannedNotification(
          id: NotificationIds.windDown,
          at: at,
          title: NotificationsStrings.windDownTitle,
          body: NotificationsStrings.windDownBody,
          channel: NotificationChannelKind.reminders,
          repeat: NotificationRepeat.daily,
        ),
      );
    }

    if (prefs.weeklyReview) {
      var d = 0;
      DateTime at() => DateTime(today.year, today.month, today.day + d, reviewHour);
      while (at().weekday != DateTime.friday || !at().isAfter(now)) {
        d++;
      }
      out.add(
        PlannedNotification(
          id: NotificationIds.weeklyReview,
          at: at(),
          title: NotificationsStrings.weeklyReviewTitle,
          body: NotificationsStrings.weeklyReviewBody,
          channel: NotificationChannelKind.reminders,
          repeat: NotificationRepeat.weekly,
        ),
      );
    }
    return out;
  }

  /// Ramadan suhoor reminder (F4): [NotificationPlanInput.suhoorBefore]
  /// before Fajr of a Ramadan [day]. Null when off, not Ramadan, or past.
  static PlannedNotification? suhoor(NotificationPlanInput input, DateTime day, int offset) {
    final before = input.suhoorBefore;
    if (before == null || !input.isRamadan(day)) return null;
    final fajr = input.prayerTimes(day)[Prayer.fajr];
    final at = fajr.subtract(before);
    if (!at.isAfter(input.now)) return null;
    return PlannedNotification(
      id: NotificationIds.suhoor(offset),
      at: at,
      title: RamadanStrings.suhoorTitle,
      body: RamadanStrings.suhoorBody(NotificationsStrings.clock(fajr)),
      channel: NotificationChannelKind.reminders,
      payload: morningPayload,
    );
  }

  /// 07:30 "morning brief" (02-features L6): the day's main task + gym day
  /// or not + tonight's sleep target. Null when off or already past.
  static PlannedNotification? morning(NotificationPlanInput input, DateTime day, int offset) {
    if (!input.prefs.morning) return null;
    final at = DateTime(day.year, day.month, day.day, morningHour, morningMinute);
    if (!at.isAfter(input.now)) return null;
    final task = input.dayLog(day)?.mainTask;
    final t = input.targets;
    return PlannedNotification(
      id: NotificationIds.morning(offset),
      at: at,
      title: NotificationsStrings.morningTitle,
      body: NotificationsStrings.morningBrief(
        // Only today's count is trustworthy; later days are rebuilt anyway.
        task: task,
        openTasks: offset == 0 ? input.openTasksToday : null,
        gymDay: t.isGymDay(day),
        sleepAt: NotificationsStrings.clock(
          DateTime(day.year, day.month, day.day, t.sleepHour, t.sleepMinute),
        ),
      ),
      channel: NotificationChannelKind.reminders,
      payload: morningPayload,
    );
  }

  /// 21:30 nudge (L3): names what is still missing on [day] (prayers whose
  /// time came, Quran, the Tomorrow card) and is skipped when nothing is.
  /// Later days can't be known yet: a generic body, rebuilt daily anyway.
  static PlannedNotification? evening(NotificationPlanInput input, DateTime day, int offset) {
    if (!input.prefs.logReminder) return null;
    final at = DateTime(day.year, day.month, day.day, logHour, logMinute);
    if (!at.isAfter(input.now)) return null;
    final log = input.dayLog(day) ?? DayLog.empty('', day);
    // A sick / off day (day mode) gets no "what is missing" nudge.
    if (log.mode.pausesStreaks) return null;
    final String title;
    final String body;
    if (offset > 0) {
      title = NotificationsStrings.logTitle;
      body = NotificationsStrings.logBody;
    } else {
      final missing = missingAt(input, day, at, log);
      if (missing.isEmpty) return null;
      title = log.isUntouched
          ? NotificationsStrings.logTitle
          : NotificationsStrings.logTitlePartial;
      body = NotificationsStrings.missing(missing);
    }
    return PlannedNotification(
      id: NotificationIds.logReminder(day),
      at: at,
      title: title,
      body: body,
      channel: NotificationChannelKind.reminders,
      payload: eveningPayload,
    );
  }

  /// What the 21:30 nudge lists, in display order. All five prayers
  /// missing collapse into one word ("الصلاة") to keep the line short.
  static List<String> missingAt(
    NotificationPlanInput input,
    DateTime day,
    DateTime at,
    DayLog log,
  ) {
    final times = input.prayerTimes(day);
    final prayers = [
      for (final p in Prayer.values)
        if (!times[p].isAfter(at) && !_logged(log, p)) p,
    ];
    return [
      if (prayers.length == Prayer.values.length)
        NotificationsStrings.missingPrayers
      else
        for (final p in prayers) prayerName(p),
      if (log.quranPages == 0) NotificationsStrings.missingQuran,
      if (!input.shutdownDone(day)) NotificationsStrings.missingShutdown,
    ];
  }

  static bool _logged(DayLog d, Prayer p) => switch (p) {
    Prayer.fajr => d.fajr,
    Prayer.dhuhr => d.dhuhr,
    Prayer.asr => d.asr,
    Prayer.maghrib => d.maghrib,
    Prayer.isha => d.isha,
  };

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
        // Ramadan: Maghrib is iftar (no separate notification).
        title: p == Prayer.maghrib && input.isRamadan(day)
            ? RamadanStrings.iftarTitle
            : NotificationsStrings.prayerTitle(prayerName(p)),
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
