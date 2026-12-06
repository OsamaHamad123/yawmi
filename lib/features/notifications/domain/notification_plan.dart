import 'package:equatable/equatable.dart';

import '../../../core/l10n/notifications_strings.dart';
import '../../../core/l10n/ramadan_strings.dart';
import '../../../core/l10n/work_strings.dart';
import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../today/domain/main_task_slot.dart';
import '../../today/domain/now_suggestion.dart';
import 'notification_ids.dart';
import 'notification_prefs.dart';
import 'prayer_action.dart';
import 'reminder_action.dart';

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
    this.actions = const [],
    this.prayedPrayer,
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

  /// Background action buttons of a reminder ("رايح أنام", "+صفحة", …).
  final List<ReminderAction> actions;

  /// The prayer the "صلّيت" button ([ReminderAction.prayedLatest]) will log,
  /// when known at planning time: the button then names it ("صلّيت الظهر"),
  /// so a nudge listing two missing prayers isn't ambiguous.
  final Prayer? prayedPrayer;

  @override
  List<Object?> get props => [
    id,
    at,
    title,
    body,
    channel,
    repeat,
    payload,
    prayerMark,
    actions,
    prayedPrayer,
  ];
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
    this.claudeMainTask = _none,
    this.mainTaskSlot = _noSlot,
    this.unloggedClient = _none,
  });

  static MainTaskSlot? _noSlot(DateTime _) => null;

  static String? _none(DateTime _) => null;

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

  /// Ramadan mode on for a date (F4): Maghrib is announced as iftar, the
  /// brief and the wind-down move later (see [NotificationPlanner]).
  final bool Function(DateTime day) isRamadan;

  /// Suhoor reminder this long before Fajr on Ramadan days; null = off.
  final Duration? suhoorBefore;

  /// Claude's plan for a date (cached `ai_notes`, docs/ai/nightly.md): the
  /// brief's task when the day has none of its own.
  final String? Function(DateTime day) claudeMainTask;

  /// When the day's main task gets done (the ritual's "إمتى؟"): a reminder
  /// fires then.
  final MainTaskSlot? Function(DateTime day) mainTaskSlot;

  /// A client with no hours logged that day (plan v3): the nudge asks
  /// "اشتغلت على X اليوم؟". Null = nothing to ask.
  final String? Function(DateTime day) unloggedClient;
}

/// Builds the full schedule. Only future times are returned.
abstract final class NotificationPlanner {
  static const reviewHour = 10;

  /// Ramadan days (TODO "Ramadan brief/wind-down shift"): the day starts
  /// later after suhoor + Fajr, and the night ends after tarawih. These are
  /// the earliest times on those days; a later personal time is kept.
  static const ramadanMorningHour = 10, ramadanMorningMinute = 0;
  static const ramadanWindDownHour = 23, ramadanWindDownMinute = 30;

  /// Hours before this belong to the previous (logical) day, as in
  /// [Dates.logicalDate]: a 00:30 wind-down is the night of the day before.
  static int get _dayStartHour => Dates.logicalDayStartHour;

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
      if (mainTask(input, day, offset) case final n?) out.add(n);
      if (evening(input, day, offset) case final n?) out.add(n);
      if (windDown(input, day, offset) case final n?) out.add(n);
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
    final prefs = input.prefs;
    if (!prefs.morning) return null;
    var (h, m) = (prefs.morningHour, prefs.morningMinute);
    if (input.isRamadan(day)) (h, m) = _later((h, m), (ramadanMorningHour, ramadanMorningMinute));
    final at = _on(day, h, m);
    if (!at.isAfter(input.now)) return null;
    final own = input.dayLog(day)?.mainTask;
    final hasOwn = own != null && own.trim().isNotEmpty;
    final task = hasOwn ? own : input.claudeMainTask(day);
    final t = input.targets;
    return PlannedNotification(
      id: NotificationIds.morning(offset),
      at: at,
      title: NotificationsStrings.morningTitle,
      body: NotificationsStrings.morningBrief(
        // Only today's count is trustworthy; later days are rebuilt anyway.
        task: task,
        fromClaude: !hasOwn && task != null,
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

  /// The main task at the time picked for it (after a prayer / 09:00).
  /// Null without a picked time, a task, or once it is done or past.
  static PlannedNotification? mainTask(NotificationPlanInput input, DateTime day, int offset) {
    if (!input.prefs.morning) return null;
    final slot = input.mainTaskSlot(day);
    if (slot == null) return null;
    final log = input.dayLog(day);
    final task = log?.mainTask?.trim();
    if (task == null || task.isEmpty || log!.mainTaskDone) return null;
    final at = slot.at(input.prayerTimes(day));
    if (!at.isAfter(input.now)) return null;
    return PlannedNotification(
      id: NotificationIds.mainTask(offset),
      at: at,
      title: NotificationsStrings.mainTaskTitle,
      body: task,
      channel: NotificationChannelKind.reminders,
      payload: morningPayload,
    );
  }

  /// 21:30 nudge (L3): names what is still missing on [day] (prayers whose
  /// time came, Quran, the Tomorrow card) and is skipped when nothing is.
  /// Later days can't be known yet: a generic body, rebuilt daily anyway.
  static PlannedNotification? evening(NotificationPlanInput input, DateTime day, int offset) {
    final prefs = input.prefs;
    if (!prefs.logReminder) return null;
    final at = _on(day, prefs.logHour, prefs.logMinute);
    if (!at.isAfter(input.now)) return null;
    final log = input.dayLog(day) ?? DayLog.empty('', day);
    // A sick / off day (day mode) gets no "what is missing" nudge.
    if (log.mode.pausesStreaks) return null;
    final String title;
    final String body;
    // Later days can't know what will be missing: offer both buttons.
    var actions = const [ReminderAction.prayedLatest, ReminderAction.quranPage];
    Prayer? prayed;
    if (offset > 0) {
      title = NotificationsStrings.logTitle;
      body = NotificationsStrings.logBody;
    } else {
      final missing = missingAt(input, day, at, log);
      final work = switch (input.unloggedClient(day)) {
        final client? => WorkStrings.nudgeLine(client),
        null => null,
      };
      if (missing.isEmpty && work == null) return null;
      final due = duePrayers(input, day, at, log);
      // PrayedLatest logs the latest due prayer that isn't logged yet.
      prayed = due.isEmpty ? null : due.last;
      actions = [
        if (prayed != null) ReminderAction.prayedLatest,
        if (log.quranPages == 0) ReminderAction.quranPage,
      ];
      title = log.isUntouched
          ? NotificationsStrings.logTitle
          : NotificationsStrings.logTitlePartial;
      // A prayer or the Quran still open (not just the Tomorrow card).
      final core = due.isNotEmpty || log.quranPages == 0;
      body = [
        if (missing.isNotEmpty) NotificationsStrings.missing(missing),
        ?work,
        if (core) NotificationsStrings.minimumDayLine,
      ].join('\n');
    }
    return PlannedNotification(
      id: NotificationIds.logReminder(day),
      at: at,
      title: title,
      body: body,
      channel: NotificationChannelKind.reminders,
      payload: eveningPayload,
      actions: actions,
      prayedPrayer: prayed,
    );
  }

  /// Wind-down ("ابدأ تطفي الشاشات") of [day]'s night with "رايح أنام".
  /// A time before 05:00 fires after midnight (the next calendar date).
  /// Ramadan nights: not before [ramadanWindDownHour] (after tarawih).
  static PlannedNotification? windDown(NotificationPlanInput input, DateTime day, int offset) {
    final prefs = input.prefs;
    if (!prefs.windDown) return null;
    var (h, m) = (prefs.windDownHour, prefs.windDownMinute);
    if (input.isRamadan(day)) {
      (h, m) = _later((h, m), (ramadanWindDownHour, ramadanWindDownMinute));
    }
    final at = _on(h < _dayStartHour ? Dates.addDays(day, 1) : day, h, m);
    if (!at.isAfter(input.now)) return null;
    return PlannedNotification(
      id: NotificationIds.windDown(offset),
      at: at,
      title: NotificationsStrings.windDownTitle,
      body: NotificationsStrings.windDownBody,
      channel: NotificationChannelKind.reminders,
      actions: const [ReminderAction.sleepNow],
    );
  }

  static DateTime _on(DateTime day, int h, int m) => DateTime(day.year, day.month, day.day, h, m);

  /// The later of two clock times in logical-day order (00:30 is after
  /// 23:30: it is the same night).
  static (int, int) _later((int, int) a, (int, int) b) {
    int key((int, int) t) => ((t.$1 - _dayStartHour) % 24) * 60 + t.$2;
    return key(a) >= key(b) ? a : b;
  }

  /// Prayers of [day] whose time came by [at] and that aren't logged.
  static List<Prayer> duePrayers(
    NotificationPlanInput input,
    DateTime day,
    DateTime at,
    DayLog log,
  ) {
    final times = input.prayerTimes(day);
    return [
      for (final p in Prayer.values)
        if (!times[p].isAfter(at) && !_logged(log, p)) p,
    ];
  }

  /// What the 21:30 nudge lists, in display order. All five prayers
  /// missing collapse into one word ("الصلاة") to keep the line short.
  static List<String> missingAt(
    NotificationPlanInput input,
    DateTime day,
    DateTime at,
    DayLog log,
  ) {
    final prayers = duePrayers(input, day, at, log);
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
