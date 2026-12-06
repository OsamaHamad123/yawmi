import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/home_widget/domain/widget_actions.dart';
import 'package:yawmi/features/notifications/background/notifications_background.dart';
import 'package:yawmi/features/notifications/data/notification_action_handler.dart';
import 'package:yawmi/features/notifications/data/prayer_mark_store.dart';
import 'package:yawmi/features/notifications/domain/day_action.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/notifications/domain/prayer_action.dart';
import 'package:yawmi/features/notifications/domain/reminder_action.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';

class _MockScheduler extends Mock implements NotificationScheduler {}

class _FakeDays implements DayRepository {
  final cache = <String, DayLog>{};
  final saved = <DayLog>[];

  @override
  DayLog cachedDay(DateTime date) => cache[Dates.key(date)] ?? DayLog.empty('u1', date);

  @override
  Future<DayLog> fetchDay(DateTime date) async => cachedDay(date);

  @override
  Future<void> saveDay(DayLog day) async {
    cache[Dates.key(day.date)] = day;
    saved.add(day);
  }

  @override
  Future<int> migrateLegacyLateMarks() async => 0;
}

DayPrayerTimes _times(DateTime d) {
  DateTime at(int h, int m) => DateTime(d.year, d.month, d.day, h, m);
  return DayPrayerTimes(d, {
    Prayer.fajr: at(5, 4),
    Prayer.dhuhr: at(11, 47),
    Prayer.asr: at(14, 36),
    Prayer.maghrib: at(16, 58),
    Prayer.isha: at(18, 20),
  });
}

void main() {
  final dec5 = DateTime(2026, 12, 5);
  final empty = DayLog.empty('u1', dec5);

  group('DayAction', () {
    test('json round-trips every kind; v2.2 prayer marks still parse', () {
      final all = <DayAction>[
        PrayerDone(PrayerMark(dec5, Prayer.asr)),
        PrayedLatest(dec5, DateTime(2026, 12, 5, 21, 40)),
        QuranPage(dec5),
        QuranPagesAtLeast(dec5, 4),
        GymDone(dec5),
        SleepAt(dec5, '23:10:00'),
      ];
      for (final a in all) {
        expect(DayAction.fromJson(a.toJson()), a, reason: a.type);
      }
      expect(
        DayAction.fromJson(PrayerMark(dec5, Prayer.isha).toJson()),
        PrayerDone(PrayerMark(dec5, Prayer.isha)),
      );
      for (final bad in [
        null,
        'x',
        {'type': 'gym'},
        {'type': 'nope', 'date': '2026-12-05'},
        {'type': 'quran_at_least', 'date': '2026-12-05', 'pages': 0},
        {'type': 'sleep', 'date': '2026-12-05', 'time': 'late'},
      ]) {
        expect(DayAction.fromJson(bad), isNull, reason: '$bad');
      }
    });

    test('settled actions are idempotent', () {
      final day = empty.copyWith(quranPages: 3);
      final page = QuranPage(dec5).settle(day)!;
      expect(page, QuranPagesAtLeast(dec5, 4));
      final once = page.applyTo(day);
      expect(once.quranPages, 4);
      expect(page.applyTo(once).quranPages, 4);
      // Never lowers a count the app raised meanwhile.
      expect(page.applyTo(day.copyWith(quranPages: 9)).quranPages, 9);

      final gym = GymDone(dec5).applyTo(GymDone(dec5).applyTo(empty));
      expect(gym.gym, isTrue);
    });

    test('"صلّيت" on the nudge picks the latest due prayer not logged', () {
      final at = DateTime(2026, 12, 5, 21, 30);
      final some = empty.copyWith(fajr: true, isha: true);
      expect(
        PrayedLatest(dec5, at).settle(some, times: _times(dec5)),
        PrayerDone(PrayerMark(dec5, Prayer.maghrib)),
      );
      // Only prayers whose time came count.
      expect(
        PrayedLatest(dec5, DateTime(2026, 12, 5, 12)).settle(empty, times: _times(dec5)),
        PrayerDone(PrayerMark(dec5, Prayer.dhuhr)),
      );
      final all = some.copyWith(dhuhr: true, asr: true, maghrib: true);
      expect(PrayedLatest(dec5, at).settle(all, times: _times(dec5)), isNull);
      expect(PrayedLatest(dec5, at).settle(empty), isNull, reason: 'no times');
      // Logged on time: the late list is untouched.
      final out = PrayerDone(PrayerMark(dec5, Prayer.maghrib)).applyTo(some);
      expect(out.maghrib, isTrue);
      expect(out.latePrayers, isEmpty);
    });

    test('"رايح أنام" after midnight lands on the logical day', () {
      expect(SleepAt.now(DateTime(2026, 12, 6, 0, 40)), SleepAt(dec5, '00:40:00'));
      expect(SleepAt.now(DateTime(2026, 12, 5, 23, 5)), SleepAt(dec5, '23:05:00'));
      expect(SleepAt(dec5, '23:05:00').applyTo(empty).sleepAt, '23:05:00');
    });

    test('reminder buttons map to actions, the nudge date wins', () {
      final next = DateTime(2026, 12, 6, 7);
      expect(ReminderAction.byId('quranPage'), ReminderAction.quranPage);
      expect(ReminderAction.byId('prayer_done'), isNull);
      expect(ReminderAction.quranPage.toDayAction(next, day: dec5), QuranPage(dec5));
      expect(ReminderAction.quranPage.toDayAction(next), QuranPage(DateTime(2026, 12, 6)));
      expect(ReminderAction.prayedLatest.toDayAction(next, day: dec5), PrayedLatest(dec5, next));
      expect(ReminderAction.sleepNow.toDayAction(DateTime(2026, 12, 6, 1)), isA<SleepAt>());
    });

    test('widget URIs parse to actions', () {
      expect(WidgetActions.parse(WidgetActions.quran(dec5)), QuranPage(dec5));
      expect(WidgetActions.parse(WidgetActions.gym(dec5)), GymDone(dec5));
      expect(
        WidgetActions.parse(WidgetActions.prayer(PrayerMark(dec5, Prayer.asr))),
        PrayerDone(PrayerMark(dec5, Prayer.asr)),
      );
      expect(WidgetActions.parse(Uri.parse('daabwidget://quran')), isNull);
      expect(WidgetActions.parse(Uri.parse('daab://log/quran?date=2026-12-05')), isNull);
      expect(WidgetActions.parse(Uri.parse('daabwidget://wife?date=2026-12-05')), isNull);
    });
  });

  group('NotificationActionHandler', () {
    late LocalStore store;
    late Directory dir;
    late _FakeDays days;
    late _MockScheduler scheduler;
    late NotificationActionHandler handler;

    setUpAll(() async {
      dir = Directory.systemTemp.createTempSync('yawmi_actions_');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    setUp(() {
      days = _FakeDays();
      scheduler = _MockScheduler();
      when(() => scheduler.onDayLogged(any())).thenAnswer((_) async {});
      handler = NotificationActionHandler(
        days: days,
        scheduler: scheduler,
        store: store,
        prayerTimes: _times,
      );
    });

    tearDown(() => store.clearAll());

    tearDownAll(() async {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });

    test('bridge day actions save through the repository', () async {
      final updates = <DateTime>[];
      final sub = handler.dayUpdates.listen(updates.add);
      for (final a in <DayAction>[
        QuranPage(dec5),
        QuranPage(dec5),
        GymDone(dec5),
        SleepAt(dec5, '23:40:00'),
        PrayedLatest(dec5, DateTime(2026, 12, 5, 21, 30)),
      ]) {
        final handled = await handler.onBridgeMessage({
          NotificationMessages.type: NotificationMessages.dayAction,
          NotificationMessages.action: a.toJson(),
        });
        expect(handled, isTrue);
      }
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      final day = days.cachedDay(dec5);
      expect((day.quranPages, day.gym, day.sleepAt, day.isha), (2, true, '23:40:00', true));
      expect(days.saved, hasLength(5));
      verify(() => scheduler.onDayLogged(dec5)).called(5);
      expect(updates, hasLength(5));
    });

    test('nothing due: no save, no update', () async {
      days.cache[Dates.key(dec5)] = empty.copyWith(
        fajr: true,
        dhuhr: true,
        asr: true,
        maghrib: true,
        isha: true,
      );
      final out = await handler.apply(PrayedLatest(dec5, DateTime(2026, 12, 5, 21, 30)));
      expect(out, isNull);
      expect(days.saved, isEmpty);
      verifyNever(() => scheduler.onDayLogged(any()));
    });

    test('malformed day action is dropped (handled, no retry)', () async {
      expect(
        await handler.onBridgeMessage({
          NotificationMessages.type: NotificationMessages.dayAction,
          NotificationMessages.action: {'type': 'quran_page'},
        }),
        isTrue,
      );
      expect(days.saved, isEmpty);
    });

    test('background writes the cache once; replay does not double-count', () async {
      final marks = PrayerMarkStore(store);
      await marks.applyInCache(QuranPage(dec5));
      await marks.applyInCache(QuranPage(dec5));
      await marks.applyInCache(GymDone(dec5));
      await marks.applyInCache(PrayedLatest(dec5, DateTime(2026, 12, 5, 15)), times: _times(dec5));
      final cached = DayLog.fromJson(store.get('days', '2026-12-05')!);
      expect((cached.quranPages, cached.gym, cached.asr), (2, true, true));
      expect(marks.pending(), [
        QuranPagesAtLeast(dec5, 1),
        QuranPagesAtLeast(dec5, 2),
        GymDone(dec5),
        PrayerDone(PrayerMark(dec5, Prayer.asr)),
      ]);

      // The app starts with the same cached day (real DayRepository reads
      // the same box) and replays: the counts stay.
      days.cache[Dates.key(dec5)] = cached;
      await handler.replayPending();
      final day = days.cachedDay(dec5);
      expect((day.quranPages, day.gym, day.asr), (2, true, true));
      expect(marks.pending(), isEmpty);
    });

    test('replay of a v2.2 pending prayer mark still works', () async {
      await store.put('settings', 'notif.pending_marks', {
        'items': [PrayerMark(dec5, Prayer.fajr).toJson()],
      });
      await handler.replayPending();
      expect(days.cachedDay(dec5).fajr, isTrue);
    });
  });
}
