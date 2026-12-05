import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';

void main() {
  late LocalStore store;
  late Directory dir;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('yawmi_notif_');
    store = LocalStore();
    await store.initForTest(dir.path);
  });

  tearDown(() => store.clear('settings'));

  tearDownAll(() async {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('empty store gives defaults: all on, wind-down 22:00', () {
    final prefs = NotificationPrefs.fromStore(store);
    expect(prefs, NotificationPrefs.defaults);
    for (final p in Prayer.values) {
      expect(prefs.prayerOn(p), isTrue);
    }
    expect(prefs.morning && prefs.logReminder && prefs.windDown && prefs.weeklyReview, isTrue);
    expect((prefs.windDownHour, prefs.windDownMinute), (22, 0));
  });

  test('save then load round-trips every field', () async {
    final prefs = NotificationPrefs.defaults
        .withPrayer(Prayer.asr, on: false)
        .copyWith(
          morning: false,
          logReminder: false,
          windDownHour: 23,
          windDownMinute: 15,
          weeklyReview: false,
        );
    await prefs.saveTo(store);

    final loaded = NotificationPrefs.fromStore(store);
    expect(loaded, prefs);
    expect(loaded.prayerOn(Prayer.asr), isFalse);
    expect(loaded.prayerOn(Prayer.fajr), isTrue);
    expect(loaded.windDown, isTrue);
  });

  test('notification ids never collide across types and days', () {
    final ids = <int>{
      for (var d = 0; d < 7; d++)
        for (final p in Prayer.values) NotificationIds.prayer(d, p),
      for (var d = 0; d < 7; d++) NotificationIds.morning(d),
      for (var d = 0; d < 7; d++)
        NotificationIds.logReminder(DateTime(2026, 12, 28).add(Duration(days: d))),
      NotificationIds.windDown,
      NotificationIds.weeklyReview,
    };
    expect(ids.length, 7 * 5 + 7 + 7 + 2);
    expect(NotificationIds.logReminder(DateTime(2026, 12, 5)), 30261205);
  });
}
