import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/notifications/background/notifications_background.dart';
import 'package:yawmi/features/notifications/data/local_notification_scheduler.dart';
import 'package:yawmi/features/notifications/data/notification_action_handler.dart';
import 'package:yawmi/features/notifications/data/prayer_mark_store.dart';
import 'package:yawmi/features/notifications/domain/day_action.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/notifications/domain/prayer_action.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';

class _MockScheduler extends Mock implements NotificationScheduler {}

/// In-memory DayRepository that records saves.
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

void main() {
  final dec5 = DateTime(2026, 12, 5);

  group('PrayerAction payload', () {
    test('round-trips', () {
      const p = Prayer.maghrib;
      final mark = PrayerMark(dec5, p);
      expect(PrayerAction.payload(mark), 'prayer|2026-12-05|maghrib');
      expect(PrayerAction.parse(PrayerAction.payload(mark)), mark);
      expect(PrayerMark.fromJson(mark.toJson()), mark);
    });

    test('rejects garbage', () {
      for (final bad in [
        null,
        '',
        'prayer|2026-12-05',
        'x|2026-12-05|fajr',
        'prayer|nope|fajr',
        'prayer|2026-12-05|lunch',
      ]) {
        expect(PrayerAction.parse(bad), isNull, reason: '$bad');
      }
      expect(PrayerMark.fromJson('fajr'), isNull);
    });

    test('applyTo sets only that prayer and keeps the rest', () {
      final day = DayLog.empty('u1', dec5).copyWith(quranPages: 4, fajr: true);
      final out = PrayerMark(dec5, Prayer.isha).applyTo(day);
      expect((out.fajr, out.dhuhr, out.isha, out.quranPages), (true, false, true, 4));
    });
  });

  group('cache + replay', () {
    late LocalStore store;
    late Directory dir;

    setUpAll(() async {
      dir = Directory.systemTemp.createTempSync('yawmi_marks_');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    tearDown(() => store.clearAll());

    tearDownAll(() async {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });

    test('background mark writes the cached day and dedups pending', () async {
      await store.setString(LocalNotificationScheduler.userIdKey, 'u1');
      await store.put('days', '2026-12-05', DayLog.empty('u1', dec5).copyWith(gym: true).toJson());
      final marks = PrayerMarkStore(store);

      await marks.markInCache(PrayerMark(dec5, Prayer.fajr));
      await marks.markInCache(PrayerMark(dec5, Prayer.fajr));
      await marks.markInCache(PrayerMark(DateTime(2026, 12, 6), Prayer.dhuhr));

      final day5 = DayLog.fromJson(store.get('days', '2026-12-05')!);
      expect((day5.fajr, day5.gym), (true, true));
      final day6 = DayLog.fromJson(store.get('days', '2026-12-06')!);
      expect((day6.userId, day6.dhuhr), ('u1', true));
      expect(marks.pending(), [
        PrayerDone(PrayerMark(dec5, Prayer.fajr)),
        PrayerDone(PrayerMark(DateTime(2026, 12, 6), Prayer.dhuhr)),
      ]);
    });

    test('replay saves through the repository, cancels the nag, clears', () async {
      final days = _FakeDays();
      final scheduler = _MockScheduler();
      when(() => scheduler.onDayLogged(any())).thenAnswer((_) async {});
      final handler = NotificationActionHandler(days: days, scheduler: scheduler, store: store);
      await PrayerMarkStore(store).markInCache(PrayerMark(dec5, Prayer.asr));

      final updates = <DateTime>[];
      final sub = handler.dayUpdates.listen(updates.add);
      await handler.replayPending();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(days.saved.single.asr, isTrue);
      verify(() => scheduler.onDayLogged(dec5)).called(1);
      expect(updates, [dec5]);
      expect(PrayerMarkStore(store).pending(), isEmpty);

      await handler.replayPending(); // Nothing left: no extra save.
      expect(days.saved, hasLength(1));
    });

    test('bridge messages: prayer done and reschedule', () async {
      final days = _FakeDays();
      final scheduler = _MockScheduler();
      when(() => scheduler.onDayLogged(any())).thenAnswer((_) async {});
      when(scheduler.rescheduleAll).thenAnswer((_) async {});
      final handler = NotificationActionHandler(days: days, scheduler: scheduler, store: store);

      expect(
        await handler.onBridgeMessage({
          NotificationMessages.type: NotificationMessages.prayerDone,
          NotificationMessages.mark: PrayerMark(dec5, Prayer.dhuhr).toJson(),
        }),
        isTrue,
      );
      expect(days.cachedDay(dec5).dhuhr, isTrue);

      expect(
        await handler.onBridgeMessage({NotificationMessages.type: NotificationMessages.reschedule}),
        isTrue,
      );
      verify(scheduler.rescheduleAll).called(1);

      expect(await handler.onBridgeMessage({NotificationMessages.type: 'other'}), isFalse);
    });
  });
}
