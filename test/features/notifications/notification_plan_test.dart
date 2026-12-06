import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/notifications_strings.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/notifications/data/local_notification_scheduler.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';
import 'package:yawmi/features/notifications/domain/notification_plan.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';
import 'package:yawmi/features/notifications/domain/prayer_action.dart';
import 'package:yawmi/features/notifications/domain/reminder_action.dart';
import 'package:yawmi/features/today/domain/main_task_slot.dart';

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
  DayLog? Function(DateTime)? dayLog,
  bool Function(DateTime)? shutdownDone,
  int? openTasks,
  bool Function(DateTime)? isRamadan,
  String? Function(DateTime)? claudeMainTask,
  MainTaskSlot? Function(DateTime)? mainTaskSlot,
  String? Function(DateTime)? unloggedClient,
}) => NotificationPlanner.plan(
  NotificationPlanInput(
    now: now,
    prefs: prefs,
    prayerTimes: _times,
    dayLog: dayLog ?? (_) => null,
    shutdownDone: shutdownDone ?? (_) => false,
    openTasksToday: openTasks,
    isRamadan: isRamadan ?? (_) => false,
    claudeMainTask: claudeMainTask ?? (_) => null,
    mainTaskSlot: mainTaskSlot ?? (_) => null,
    unloggedClient: unloggedClient ?? (_) => null,
  ),
);

PlannedNotification _byId(List<PlannedNotification> plan, int id) =>
    plan.firstWhere((n) => n.id == id);

bool _has(List<PlannedNotification> plan, int id) => plan.any((n) => n.id == id);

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

  group('07:30 morning brief', () {
    // Saturday 06:00; Sunday is a default gym day, Saturday is not.
    final early = DateTime(2026, 12, 5, 6);
    final sat = DateTime(2026, 12, 5);
    final sun = DateTime(2026, 12, 6);

    test('main task + gym or not + sleep target, tap opens Today', () {
      final plan = _plan(
        now: early,
        dayLog: (d) => Dates.key(d) == Dates.key(sun)
            ? DayLog.empty('u', d).copyWith(mainTask: 'Ship the API')
            : null,
      );
      final today = _byId(plan, NotificationIds.morning(0));
      final tomorrow = _byId(plan, NotificationIds.morning(1));
      expect(today.title, 'شو مطلوب منك اليوم');
      expect(today.body, 'اختار مهمتك الأساسية · راحة من الجيم · النوم ١١:٠٠');
      expect(tomorrow.body, 'المهمة: Ship the API · يوم جيم · النوم ١١:٠٠');
      expect(today.payload, NotificationPlanner.morningPayload);
      expect(today.at, DateTime(sat.year, sat.month, sat.day, 7, 30));
    });

    test('no main task: falls back to the open count (today only)', () {
      final plan = _plan(now: early, openTasks: 3);
      expect(_byId(plan, NotificationIds.morning(0)).body, startsWith('اختار مهمة أساسية من ٣'));
      expect(_byId(plan, NotificationIds.morning(1)).body, startsWith('اختار مهمتك الأساسية'));
    });

    test("Claude's plan fills a day without its own main task", () {
      final plan = _plan(
        now: early,
        dayLog: (d) =>
            Dates.key(d) == Dates.key(sun) ? DayLog.empty('u', d).copyWith(mainTask: 'Mine') : null,
        claudeMainTask: (_) => 'Read 2 pages',
      );
      expect(
        _byId(plan, NotificationIds.morning(0)).body,
        startsWith('اقتراح Claude: Read 2 pages'),
      );
      // The user's own task wins.
      expect(_byId(plan, NotificationIds.morning(1)).body, startsWith('المهمة: Mine'));
    });

    test('a long task is shortened; skipped once past 07:30', () {
      final plan = _plan(
        now: early,
        dayLog: (d) => DayLog.empty('u', d).copyWith(mainTask: 'x' * 100),
      );
      expect(_byId(plan, NotificationIds.morning(0)).body, contains('…'));
      expect(_has(_plan(now: now), NotificationIds.morning(0)), isFalse);
    });
  });

  group('main task at its picked time', () {
    // Saturday 2026-12-05, 13:00: Asr is at 14:36.
    final sat = DateTime(2026, 12, 5);
    final now = DateTime(2026, 12, 5, 13);
    DayLog withTask(DateTime d, {bool done = false}) =>
        DayLog.empty('u', d).copyWith(mainTask: 'أرسل العرض', mainTaskDone: done);

    test('fires 25 min after the picked prayer with the task', () {
      final plan = _plan(
        now: now,
        dayLog: withTask,
        mainTaskSlot: (d) => Dates.key(d) == Dates.key(sat) ? MainTaskSlot.afterAsr : null,
      );
      final n = _byId(plan, NotificationIds.mainTask(0));
      expect(n.at, DateTime(2026, 12, 5, 15, 1));
      expect(n.body, 'أرسل العرض');
      expect(_has(plan, NotificationIds.mainTask(1)), isFalse); // no time picked
    });

    test('nothing once done, without a task, or when the time passed', () {
      bool has(DayLog? Function(DateTime) log, MainTaskSlot slot) => _has(
        _plan(now: now, dayLog: log, mainTaskSlot: (_) => slot),
        NotificationIds.mainTask(0),
      );
      expect(has((d) => withTask(d, done: true), MainTaskSlot.afterAsr), isFalse);
      expect(has((_) => null, MainTaskSlot.afterAsr), isFalse);
      expect(has(withTask, MainTaskSlot.morning), isFalse); // 09:00 < 13:00
    });
  });

  group('21:30 nudge names what is missing', () {
    final sat = DateTime(2026, 12, 5);
    DayLog day({bool allPrayers = false, int quran = 0}) => DayLog.empty('u', sat).copyWith(
      fajr: true,
      dhuhr: true,
      asr: allPrayers,
      maghrib: allPrayers,
      isha: allPrayers,
      quranPages: quran,
    );

    test('untouched: everything, collapsed, and a tap opens the ritual', () {
      final nag = _byId(_plan(now: now), NotificationIds.logReminder(sat));
      expect(nag.at, DateTime(2026, 12, 5, 21, 30));
      expect(nag.title, 'ما سجّلت يومك');
      expect(nag.body, 'ناقص: الصلاة، القرآن، بطاقة بكرة\n${NotificationsStrings.minimumDayLine}');
      expect(nag.payload, NotificationPlanner.eveningPayload);
    });

    test('partly logged: only the missing prayers and items', () {
      final nag = _byId(_plan(now: now, dayLog: (_) => day()), NotificationIds.logReminder(sat));
      expect(nag.title, 'ناقص شوي من يومك');
      expect(
        nag.body,
        'ناقص: العصر، المغرب، العشاء، القرآن، بطاقة بكرة\n${NotificationsStrings.minimumDayLine}',
      );
    });

    test('only the shutdown left: says so; nothing left: no nudge today', () {
      final full = day(allPrayers: true, quran: 2);
      final onlyRitual = _plan(now: now, dayLog: (_) => full);
      expect(_byId(onlyRitual, NotificationIds.logReminder(sat)).body, 'ناقص: بطاقة بكرة');

      final done = _plan(now: now, dayLog: (_) => full, shutdownDone: (_) => true);
      expect(_has(done, NotificationIds.logReminder(sat)), isFalse);
      // Later days are unknown yet: generic, still scheduled.
      final tomorrow = _byId(done, NotificationIds.logReminder(DateTime(2026, 12, 6)));
      expect(tomorrow.body, 'دقيقة وحدة: صلاة، قرآن، وبطاقة بكرة');
    });

    test('a client with no hours today: asked, even when nothing else is missing', () {
      final full = day(allPrayers: true, quran: 2);
      final plan = _plan(
        now: now,
        dayLog: (_) => full,
        shutdownDone: (_) => true,
        unloggedClient: (_) => 'Acme',
      );
      expect(_byId(plan, NotificationIds.logReminder(sat)).body, 'اشتغلت على Acme اليوم؟');

      final both = _plan(now: now, dayLog: (_) => full, unloggedClient: (_) => 'Acme');
      expect(
        _byId(both, NotificationIds.logReminder(sat)).body,
        'ناقص: بطاقة بكرة\nاشتغلت على Acme اليوم؟',
      );
    });

    test('a sick / off day gets no nudge; a light day still does', () {
      for (final mode in ['sick', 'off']) {
        final plan = _plan(
          now: now,
          dayLog: (_) => day().copyWith(dayMode: mode),
        );
        expect(_has(plan, NotificationIds.logReminder(sat)), isFalse, reason: mode);
      }
      final light = _plan(
        now: now,
        dayLog: (_) => day().copyWith(dayMode: 'light'),
      );
      expect(_has(light, NotificationIds.logReminder(sat)), isTrue);
    });

    test('evening() alone (used by onDayLogged) matches the full plan', () {
      final input = NotificationPlanInput(
        now: now,
        prefs: NotificationPrefs.defaults,
        prayerTimes: _times,
        dayLog: (_) => day(),
      );
      expect(
        NotificationPlanner.evening(input, sat, 0),
        _byId(NotificationPlanner.plan(input), NotificationIds.logReminder(sat)),
      );
      final off = NotificationPlanInput(
        now: now,
        prefs: NotificationPrefs.defaults.copyWith(logReminder: false),
        prayerTimes: _times,
        dayLog: (_) => null,
      );
      expect(NotificationPlanner.evening(off, sat, 0), isNull);
    });
  });

  group('wind-down', () {
    test('one per day with "رايح أنام", skipped once passed', () {
      final plan = _plan(now: now);
      final today = _byId(plan, NotificationIds.windDown(0));
      expect(today.at, DateTime(2026, 12, 5, 22));
      expect(today.repeat, NotificationRepeat.none);
      expect(today.actions, [ReminderAction.sleepNow]);
      expect(_byId(plan, NotificationIds.windDown(6)).at, DateTime(2026, 12, 11, 22));

      final late = _plan(now: DateTime(2026, 12, 5, 22, 30));
      expect(_has(late, NotificationIds.windDown(0)), isFalse);
      expect(_byId(late, NotificationIds.windDown(1)).at, DateTime(2026, 12, 6, 22));
    });

    test('a time after midnight fires on the next calendar date', () {
      final prefs = NotificationPrefs.defaults.copyWith(windDownHour: 0, windDownMinute: 30);
      expect(
        _byId(_plan(now: now, prefs: prefs), NotificationIds.windDown(0)).at,
        DateTime(2026, 12, 6, 0, 30),
      );
    });

    test('Ramadan: not before 23:30, a later personal time is kept', () {
      final plan = _plan(now: now, isRamadan: (d) => d.day == 5);
      expect(_byId(plan, NotificationIds.windDown(0)).at, DateTime(2026, 12, 5, 23, 30));
      expect(_byId(plan, NotificationIds.windDown(1)).at, DateTime(2026, 12, 6, 22));

      final owl = NotificationPrefs.defaults.copyWith(windDownHour: 0, windDownMinute: 15);
      expect(
        _byId(_plan(now: now, prefs: owl, isRamadan: (_) => true), NotificationIds.windDown(0)).at,
        DateTime(2026, 12, 6, 0, 15),
      );
    });
  });

  group('editable times', () {
    test('brief and nudge use the prefs times', () {
      final prefs = NotificationPrefs.defaults.copyWith(
        morningHour: 6,
        morningMinute: 45,
        logHour: 22,
        logMinute: 15,
      );
      final plan = _plan(now: DateTime(2026, 12, 5, 6), prefs: prefs);
      expect(_byId(plan, NotificationIds.morning(0)).at, DateTime(2026, 12, 5, 6, 45));
      final sat = DateTime(2026, 12, 5);
      expect(_byId(plan, NotificationIds.logReminder(sat)).at, DateTime(2026, 12, 5, 22, 15));
    });

    test('Ramadan brief: not before 10:00', () {
      final plan = _plan(now: DateTime(2026, 12, 5, 6), isRamadan: (d) => d.day == 5);
      expect(_byId(plan, NotificationIds.morning(0)).at, DateTime(2026, 12, 5, 10));
      expect(_byId(plan, NotificationIds.morning(1)).at, DateTime(2026, 12, 6, 7, 30));
    });
  });

  group('nudge buttons', () {
    test('offer only what is missing today, both on later days', () {
      final sat = DateTime(2026, 12, 5);
      final plan = _plan(now: now, dayLog: (d) => DayLog.empty('u', d).copyWith(quranPages: 2));
      expect(_byId(plan, NotificationIds.logReminder(sat)).actions, [ReminderAction.prayedLatest]);
      expect(_byId(plan, NotificationIds.logReminder(DateTime(2026, 12, 6))).actions, [
        ReminderAction.prayedLatest,
        ReminderAction.quranPage,
      ]);

      final prayed = _plan(
        now: now,
        dayLog: (d) => DayLog.empty(
          'u',
          d,
        ).copyWith(fajr: true, dhuhr: true, asr: true, maghrib: true, isha: true),
      );
      expect(_byId(prayed, NotificationIds.logReminder(sat)).actions, [ReminderAction.quranPage]);
    });

    test('"صلّيت" names the prayer it will log: the latest due one', () {
      final sat = DateTime(2026, 12, 5);
      final dec6 = DateTime(2026, 12, 6);
      final partial = _plan(
        now: now,
        dayLog: (d) => DayLog.empty('u', d).copyWith(maghrib: true, isha: true),
      );
      expect(_byId(partial, NotificationIds.logReminder(sat)).prayedPrayer, Prayer.asr);
      expect(
        LocalNotificationScheduler.actionLabel(ReminderAction.prayedLatest, prayed: Prayer.asr),
        'صلّيت العصر',
      );
      // Later days can't know yet: the plain label.
      expect(_byId(partial, NotificationIds.logReminder(dec6)).prayedPrayer, isNull);
      expect(LocalNotificationScheduler.actionLabel(ReminderAction.prayedLatest), 'صلّيت');
    });

    test('only prayers and suhoor go exact, and only with the access', () {
      PlannedNotification n(int id, NotificationChannelKind ch) =>
          PlannedNotification(id: id, at: now, title: '', body: '', channel: ch);
      final prayer = n(1, NotificationChannelKind.prayers);
      final suhoor = n(NotificationIds.suhoor(0), NotificationChannelKind.reminders);
      final nudge = n(NotificationIds.logReminder(now), NotificationChannelKind.reminders);
      AndroidScheduleMode mode(PlannedNotification x, {required bool exact}) =>
          LocalNotificationScheduler.modeFor(x, exact: exact);
      expect(mode(prayer, exact: true), AndroidScheduleMode.exactAllowWhileIdle);
      expect(mode(suhoor, exact: true), AndroidScheduleMode.exactAllowWhileIdle);
      expect(mode(nudge, exact: true), AndroidScheduleMode.inexactAllowWhileIdle);
      expect(mode(prayer, exact: false), AndroidScheduleMode.inexactAllowWhileIdle);
    });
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
