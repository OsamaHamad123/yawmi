import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/day_mode.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_prefs.dart';
import 'package:yawmi/features/today/domain/day_ritual.dart';
import 'package:yawmi/features/today/domain/today_message.dart';
import 'package:yawmi/features/today/domain/today_tile_prefs.dart';
import 'package:yawmi/features/today/presentation/ritual/ritual_cubit.dart';
import 'package:yawmi/features/today/presentation/settings/today_tiles_settings_cubit.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_state.dart';

import 'domain/fixed_times.dart';
import 'today_test_harness.dart';

/// UX audit wave B on Today: tiles budget + visibility, Quran usual step,
/// day mode, the note in the evening ritual, one message a day.
void main() {
  setUpAll(TodayFixture.registerFallbacks);

  final dec10 = DateTime(2026, 12, 10);
  DateTime ago(int n) => DateTime(2026, 12, 10 - n);

  // 2026-12-10 14:00 (Thursday, program week 1, phase 1): the wake slot.
  TodayCubit cubitFor(
    TodayFixture f, {
    TodayTilePrefs tiles = const TodayTilePrefs(),
    RamadanPrefs? ramadan,
  }) => TodayCubit(
    days: f.days,
    expenses: f.expenses,
    profile: f.profile,
    areas: f.areas,
    prayers: FixedPrayerTimes(),
    notifications: NoopNotificationScheduler(),
    clock: () => f.now,
    tilePrefs: () => tiles,
    ramadanPrefs: ramadan == null ? null : () => ramadan,
  );

  test('outreach: +1, −1 never below 0, the sheet sets it; opt-in tile', () async {
    final c = cubitFor(
      TodayFixture(),
      tiles: const TodayTilePrefs({TodayTileKind.outreach: TileVisibility.always}),
    );
    await c.load();
    expect(c.state.tiles, contains(TodayTile.outreach));
    await c.decrementOutreach();
    expect(c.state.day.outreach, 0);
    await c.incrementOutreach();
    await c.incrementOutreach();
    expect(c.state.day.outreach, 2);
    await c.setOutreach(5);
    expect(c.state.day.outreach, 5);
    await c.close();
  });

  group('tiles', () {
    test('auto: Quran, gym, the wake tile (focus/English inactive in phase 1)', () async {
      final c = cubitFor(TodayFixture());
      await c.load();
      expect(c.state.tiles, [TodayTile.quran, TodayTile.gym, TodayTile.wake]);
      await c.close();
    });

    test('hidden / always override auto', () async {
      final c = cubitFor(
        TodayFixture(),
        tiles: const TodayTilePrefs({
          TodayTileKind.gym: TileVisibility.hidden,
          TodayTileKind.focus: TileVisibility.always,
          TodayTileKind.wakeSleep: TileVisibility.always,
        }),
      );
      await c.load();
      expect(c.state.tiles, [TodayTile.quran, TodayTile.wake, TodayTile.sleep, TodayTile.focus]);
      await c.close();
    });

    test('live day keeps at most 6 (tarawih takes a tile); a past day shows all', () async {
      final f = TodayFixture();
      final c = cubitFor(
        f,
        ramadan: const RamadanPrefs(mode: RamadanMode.on),
        tiles: const TodayTilePrefs({
          TodayTileKind.focus: TileVisibility.always,
          TodayTileKind.english: TileVisibility.always,
          TodayTileKind.wakeSleep: TileVisibility.always,
        }),
      );
      await c.load();
      expect(c.state.tiles, [
        TodayTile.quran,
        TodayTile.tarawih,
        TodayTile.gym,
        TodayTile.wake,
        TodayTile.sleep,
        TodayTile.focus,
      ]);
      await c.changeDate(-1);
      expect(c.state.tiles, hasLength(7));
      await c.close();
    });
  });

  group('Quran tap = the usual session size', () {
    test('no history: 1 page', () async {
      final c = cubitFor(TodayFixture());
      await c.load();
      expect(c.state.quranStep, 1);
      expect(await c.incrementQuran(), 1);
      expect(c.state.day.quranPages, 1);
      await c.close();
    });

    test('the most common positive count of the last 7 days', () async {
      final f = TodayFixture()
        ..put(DayLog.empty('u', ago(1)).copyWith(quranPages: 5))
        ..put(DayLog.empty('u', ago(2)).copyWith(quranPages: 2))
        ..put(DayLog.empty('u', ago(4)).copyWith(quranPages: 5))
        ..put(DayLog.empty('u', ago(8)).copyWith(quranPages: 2)) // out of the window
        ..put(DayLog.empty('u', ago(9)).copyWith(quranPages: 2));
      final c = cubitFor(f);
      await c.load();
      expect(c.state.quranStep, 5);
      expect(await c.incrementQuran(), 5);
      expect(c.state.day.quranPages, 5);
      await c.close();
    });

    test('a tie picks the smaller amount', () async {
      final f = TodayFixture()
        ..put(DayLog.empty('u', ago(1)).copyWith(quranPages: 4))
        ..put(DayLog.empty('u', ago(2)).copyWith(quranPages: 2));
      final c = cubitFor(f);
      await c.load();
      expect(c.state.quranStep, 2);
      await c.close();
    });
  });

  group('day mode', () {
    test('light is the minimum day, sick halves; travel / off keep them', () async {
      final f = TodayFixture();
      final c = cubitFor(f);
      await c.load();
      expect(c.state.quranTarget, 5);
      await c.setDayMode(DayMode.light);
      expect(c.state.dayMode, DayMode.light);
      expect(c.state.quranTarget, 1);
      expect(f.cache.values.single.dayMode, 'light');
      await c.setDayMode(DayMode.travel);
      expect(c.state.quranTarget, 5);
      await c.setDayMode(DayMode.sick);
      expect(c.state.quranTarget, 3);
      await c.setDayMode(DayMode.normal);
      expect(c.state.day.dayMode, isNull);
      expect(c.state.quranTarget, 5);
      await c.close();
    });

    test('focus target follows the program week', () async {
      final c = cubitFor(TodayFixture());
      await c.load();
      expect(c.state.focusTarget, 1);
      await c.close();
    });
  });

  test('the evening ritual writes the day note', () async {
    final f = TodayFixture(now: DateTime(2026, 12, 10, 21));
    final c = cubitFor(f);
    await c.load();
    final ritual = RitualCubit(onFinish: c.completeShutdown, note: 'old');
    expect(ritual.state.note, 'old');
    ritual.setNote('  يوم هادي  ');
    expect(ritual.answers.note, 'يوم هادي');
    await ritual.finish();
    expect(f.days.cachedDay(dec10).note, 'يوم هادي');
    await ritual.close();
    await c.close();
  });

  test('ShutdownAnswers equality includes the note', () {
    expect(const ShutdownAnswers(note: 'a'), isNot(const ShutdownAnswers(note: 'b')));
  });

  group('one message a day', () {
    test('priority: comeback > anti-nag > milestone', () {
      expect(TodayMessagePolicy.pick(TodayMessage.values.toSet()), TodayMessage.comeback);
      expect(
        TodayMessagePolicy.pick({TodayMessage.milestone, TodayMessage.antiNag}),
        TodayMessage.antiNag,
      );
      expect(TodayMessagePolicy.pick({TodayMessage.milestone}), TodayMessage.milestone);
      expect(TodayMessagePolicy.pick({}), isNull);
    });

    test('a date that showed one sticks to it, even once it is gone', () {
      expect(
        TodayMessagePolicy.pick({
          TodayMessage.comeback,
          TodayMessage.milestone,
        }, shownToday: TodayMessage.milestone),
        TodayMessage.milestone,
      );
      expect(
        TodayMessagePolicy.pick({TodayMessage.antiNag}, shownToday: TodayMessage.milestone),
        isNull,
      );
    });
  });

  group('device-only stores', () {
    late LocalStore store;
    late Directory dir;

    setUpAll(() async {
      dir = Directory.systemTemp.createTempSync('yawmi_today_b_');
      store = LocalStore();
      await store.initForTest(dir.path);
    });

    tearDown(() => store.clear('settings'));

    tearDownAll(() async {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });

    test('tile prefs: empty = all auto; saved values read back', () async {
      expect(TodayTilePrefs.fromStore(store), const TodayTilePrefs());
      var changed = 0;
      final cubit = TodayTilesSettingsCubit(store, onChanged: () => changed++);
      await cubit.set(TodayTileKind.english, TileVisibility.hidden);
      await cubit.set(TodayTileKind.english, TileVisibility.hidden); // no-op
      expect(changed, 1);
      final read = TodayTilePrefs.fromStore(store);
      expect(read.of(TodayTileKind.english), TileVisibility.hidden);
      expect(read.of(TodayTileKind.quran), TileVisibility.auto);
      await cubit.close();
    });

    test('the message shown on a date is remembered for that date only', () async {
      expect(TodayMessagePolicy.shownOn(store, dec10), isNull);
      await TodayMessagePolicy.remember(store, dec10, TodayMessage.antiNag);
      expect(TodayMessagePolicy.shownOn(store, dec10), TodayMessage.antiNag);
      expect(TodayMessagePolicy.shownOn(store, ago(-1)), isNull);
    });
  });
}
