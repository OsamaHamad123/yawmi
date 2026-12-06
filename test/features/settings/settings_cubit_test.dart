import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/export/domain/export_service.dart';
import 'package:yawmi/features/money/data/budget_limits_store.dart';
import 'package:yawmi/features/notifications/domain/exact_alarm_access.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/settings/presentation/settings_cubit.dart';
import 'package:yawmi/features/settings/presentation/settings_state.dart';

class _MockProfiles extends Mock implements ProfileRepository {}

class _MockScheduler extends Mock implements NotificationScheduler {}

class _MockExactScheduler extends Mock implements NotificationScheduler, ExactAlarmAccess {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockExport extends Mock implements ExportService {}

void main() {
  late LocalStore store;
  late Directory dir;
  late _MockProfiles profiles;
  late _MockScheduler scheduler;
  late _MockAuth auth;
  late _MockExport exporter;

  final profile = Profile(userId: 'u1', programStart: DateTime(2026, 12, 6));

  setUpAll(() async {
    registerFallbackValue(profile);
    dir = Directory.systemTemp.createTempSync('yawmi_settings_');
    store = LocalStore();
    await store.initForTest(dir.path);
  });

  tearDownAll(() async {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    await store.clear('settings');
    profiles = _MockProfiles();
    scheduler = _MockScheduler();
    auth = _MockAuth();
    exporter = _MockExport();
    when(() => profiles.current()).thenReturn(profile);
    when(() => profiles.refresh()).thenAnswer((_) async => profile);
    when(() => profiles.update(any()))
        .thenAnswer((i) async => i.positionalArguments.first as Profile);
    when(() => scheduler.rescheduleAll()).thenAnswer((_) async {});
    when(() => scheduler.cancelAll()).thenAnswer((_) async {});
  });

  SettingsCubit build({ExportService? export}) =>
      SettingsCubit(profiles, scheduler, store, auth, exporter: export);

  test('initial state comes from cache synchronously', () {
    final cubit = build();
    expect(cubit.state.profile, profile);
    expect(cubit.state.prefs, NotificationPrefs.defaults);
  });

  blocTest<SettingsCubit, SettingsState>(
    'load emits the refreshed profile',
    setUp: () =>
        when(() => profiles.refresh()).thenAnswer((_) async => profile.copyWith(city: 'Giza')),
    build: build,
    act: (c) => c.load(),
    expect: () => [isA<SettingsState>().having((s) => s.profile.city, 'city', 'Giza')],
  );

  blocTest<SettingsCubit, SettingsState>(
    'setCity saves the profile and reschedules prayers',
    build: build,
    act: (c) => c.setCity(PrayerCities.byId('Alexandria')),
    expect: () => [isA<SettingsState>().having((s) => s.profile.city, 'city', 'Alexandria')],
    verify: (_) {
      verify(() => profiles.update(profile.copyWith(city: 'Alexandria'))).called(1);
      verify(() => scheduler.rescheduleAll()).called(1);
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'setUsdRate updates profile without touching notifications',
    build: build,
    act: (c) => c.setUsdRate(50.5),
    expect: () => [isA<SettingsState>().having((s) => s.profile.usdEgpRate, 'rate', 50.5)],
    verify: (_) => verifyNever(() => scheduler.rescheduleAll()),
  );

  blocTest<SettingsCubit, SettingsState>(
    'toggling a prayer persists prefs and reschedules',
    build: build,
    act: (c) => c.setPrayer(Prayer.fajr, on: false),
    expect: () => [
      isA<SettingsState>().having((s) => s.prefs.prayerOn(Prayer.fajr), 'fajr', false),
    ],
    verify: (_) {
      expect(NotificationPrefs.fromStore(store).prayerOn(Prayer.fajr), isFalse);
      verify(() => scheduler.rescheduleAll()).called(1);
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'wind-down time is saved',
    build: build,
    act: (c) => c.setWindDownTime(23, 30),
    verify: (_) {
      final saved = NotificationPrefs.fromStore(store);
      expect((saved.windDownHour, saved.windDownMinute), (23, 30));
      verify(() => scheduler.rescheduleAll()).called(1);
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'denied permission shows a message',
    setUp: () => when(() => scheduler.requestPermission()).thenAnswer((_) async => false),
    build: build,
    act: (c) => c.requestPermission(),
    expect: () => [
      isA<SettingsState>().having((s) => s.message, 'message', SettingsMessage.permissionDenied),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'export failure turns the spinner off and reports the error',
    setUp: () => when(() => exporter.exportAll()).thenThrow(Exception('boom')),
    build: () => build(export: exporter),
    act: (c) => c.export(),
    expect: () => [
      isA<SettingsState>().having((s) => s.exporting, 'exporting', true),
      isA<SettingsState>()
          .having((s) => s.exporting, 'exporting', false)
          .having((s) => s.message, 'message', SettingsMessage.exportFailed),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'offline export shares nothing and says so (the page offers a retry)',
    setUp: () =>
        when(() => exporter.exportAll()).thenThrow(const ExportOfflineException('SocketException')),
    build: () => build(export: exporter),
    act: (c) => c.export(),
    expect: () => [
      isA<SettingsState>().having((s) => s.exporting, 'exporting', true),
      isA<SettingsState>()
          .having((s) => s.exporting, 'exporting', false)
          .having((s) => s.message, 'message', SettingsMessage.exportOffline),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'export without an ExportService says it is unavailable',
    build: build,
    act: (c) => c.export(),
    expect: () => [
      isA<SettingsState>().having((s) => s.message, 'message', SettingsMessage.exportUnavailable),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'signOut signs out then wipes the cache',
    setUp: () async {
      when(() => auth.signOut()).thenAnswer((_) async {});
      await store.setBool('x', value: true);
    },
    build: build,
    act: (c) => c.signOut(),
    expect: () => [isA<SettingsState>().having((s) => s.signingOut, 'signingOut', true)],
    verify: (_) {
      verify(() => scheduler.cancelAll()).called(1);
      verify(() => auth.signOut()).called(1);
      expect(store.getBool('x'), isNull);
    },
  );

  group('haptics', () {
    tearDown(() => DsHaptics.enabled = true);

    test('on by default', () {
      expect(build().state.haptics, isTrue);
    });

    test('setHaptics applies at once and is persisted for the next start', () async {
      final cubit = build();
      await cubit.setHaptics(on: false);
      expect(DsHaptics.enabled, isFalse);
      expect(cubit.state.haptics, isFalse);
      expect(SettingsCubit.readHaptics(store), isFalse);
      expect(build().state.haptics, isFalse);
    });
  });

  test('limits: read from and written to the same store as the Money tab', () async {
    final limits = BudgetLimitsStore(store);
    await limits.write({ExpenseCategory.food: 2000});
    final cubit = SettingsCubit(profiles, scheduler, store, auth, limits: limits);
    expect(cubit.state.limits, {ExpenseCategory.food: 2000});
    await cubit.setLimits({ExpenseCategory.coffee: 500, ExpenseCategory.food: 0});
    expect(cubit.state.limits, {ExpenseCategory.coffee: 500});
    expect(limits.read(), {ExpenseCategory.coffee: 500});
  });

  group('exact prayer reminders', () {
    test('hidden (null) when the scheduler has no exact-alarm switch', () async {
      final cubit = build();
      await cubit.refreshExactPrayers();
      expect(cubit.state.exactPrayers, isNull);
    });

    test('reads the access, and asking for it updates the row', () async {
      final exact = _MockExactScheduler();
      when(exact.canScheduleExact).thenAnswer((_) async => false);
      when(exact.requestExact).thenAnswer((_) async => true);
      final cubit = SettingsCubit(profiles, exact, store, auth);
      await cubit.refreshExactPrayers();
      expect(cubit.state.exactPrayers, isFalse);
      await cubit.requestExactPrayers();
      expect(cubit.state.exactPrayers, isTrue);
      verify(exact.requestExact).called(1);
    });
  });
}
