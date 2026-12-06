import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';
import 'package:yawmi/features/onboarding/data/local_onboarding_repository.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_targets.dart';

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
          morningHour: 6,
          morningMinute: 45,
          logReminder: false,
          logHour: 22,
          logMinute: 5,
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
      for (var d = 0; d < 7; d++) NotificationIds.windDown(d),
      for (var d = 0; d < 7; d++) NotificationIds.suhoor(d),
      NotificationIds.weeklyReview,
    };
    expect(ids.length, 7 * 5 + 7 + 7 + 7 + 7 + 1);
    expect(NotificationIds.logReminder(DateTime(2026, 12, 5)), 30261205);
  });

  test('a nudge id gives its date back', () {
    final d = DateTime(2026, 12, 31);
    expect(NotificationIds.logReminderDate(NotificationIds.logReminder(d)), d);
    expect(NotificationIds.logReminderDate(NotificationIds.windDown(0)), isNull);
    expect(NotificationIds.logReminderDate(null), isNull);
  });

  test('wind-down follows the bedtime until picked', () async {
    await LocalOnboardingPrefs(store).save(const OnboardingTargets(sleepMinutes: 30));
    var prefs = NotificationPrefs.fromStore(store);
    expect((prefs.windDownHour, prefs.windDownMinute, prefs.windDownCustom), (23, 30, false));

    // Saving other prefs doesn't freeze the derived time.
    await prefs.copyWith(morning: false).saveTo(store);
    await LocalOnboardingPrefs(store).save(const OnboardingTargets(sleepMinutes: 22 * 60 + 15));
    prefs = NotificationPrefs.fromStore(store);
    expect((prefs.windDownHour, prefs.windDownMinute, prefs.morning), (21, 15, false));

    // Picked: stays, whatever the bedtime.
    await prefs.copyWith(windDownHour: 20, windDownMinute: 45).saveTo(store);
    await LocalOnboardingPrefs(store).save(const OnboardingTargets(sleepMinutes: 0));
    prefs = NotificationPrefs.fromStore(store);
    expect((prefs.windDownHour, prefs.windDownMinute, prefs.windDownCustom), (20, 45, true));
  });

  test('a v2.2 store with a non-default wind-down keeps it as picked', () async {
    await store.setInt(NotificationPrefs.windDownHourKey, 21);
    await store.setInt(NotificationPrefs.windDownMinuteKey, 30);
    final prefs = NotificationPrefs.fromStore(store);
    expect((prefs.windDownHour, prefs.windDownMinute, prefs.windDownCustom), (21, 30, true));
  });
}
