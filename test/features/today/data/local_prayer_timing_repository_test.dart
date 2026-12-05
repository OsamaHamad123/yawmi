import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/today/data/local_prayer_timing_repository.dart';

void main() {
  late LocalStore store;
  late Directory dir;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('yawmi_late_');
    store = LocalStore();
    await store.initForTest(dir.path);
  });

  tearDown(() => store.clear('settings'));

  tearDownAll(() async {
    await Hive.close();
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('late marks are per date, device-only (settings box) and removable', () async {
    final repo = LocalPrayerTimingRepository(store);
    final d = DateTime(2026, 12, 10);
    expect(repo.lateOn(d), isEmpty);

    await repo.setLate(d, Prayer.fajr, late: true);
    await repo.setLate(d, Prayer.isha, late: true);
    expect(repo.lateOn(d), {Prayer.fajr, Prayer.isha});
    expect(repo.lateOn(DateTime(2026, 12, 11)), isEmpty);
    expect(store.get('settings', 'today.late.2026-12-10'), isNotNull);
    // Nothing goes near the synced `days` box.
    expect(store.keys('days'), isEmpty);

    await repo.setLate(d, Prayer.fajr, late: false);
    await repo.setLate(d, Prayer.isha, late: false);
    expect(repo.lateOn(d), isEmpty);
    expect(store.get('settings', 'today.late.2026-12-10'), isNull);
  });
}
