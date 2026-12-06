import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/core/time/local_date.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/prayer/data/device_zone.dart';
import 'package:yawmi/features/prayer/presentation/prayer_prefs_cubit.dart';
import 'package:yawmi/features/prayer/presentation/travel_prompt_cubit.dart';
import 'package:yawmi/features/prayer/presentation/widgets/travel_prompt.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';

class _Profiles extends Fake implements ProfileRepository {
  Profile profile = Profile(userId: 'u', programStart: DateTime(2026, 12, 6));

  @override
  Profile current() => profile;

  @override
  Future<Profile> update(Profile p) async => profile = p;
}

class _Scheduler extends Mock implements NotificationScheduler {}

class _Zones implements ZoneInfo {
  _Zones(this.zone);

  String? zone;

  @override
  Future<String?> deviceZone() async => zone;

  @override
  Duration? offsetOf(String zone, DateTime now) => switch (zone) {
    'Africa/Cairo' => const Duration(hours: 2),
    'Asia/Dubai' => const Duration(hours: 4),
    'Asia/Riyadh' => const Duration(hours: 3),
    _ => null,
  };
}

void main() {
  late Directory dir;
  late LocalStore store;
  late _Profiles profiles;
  late _Scheduler scheduler;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_travel_test');
    store = LocalStore();
    await store.initForTest(dir.path);
    profiles = _Profiles();
    scheduler = _Scheduler();
    when(() => scheduler.rescheduleAll()).thenAnswer((_) async {});
  });

  tearDown(() async {
    LocalDate.resetBoundaryHour();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  TravelPromptCubit cubit(String? zone) =>
      TravelPromptCubit(profiles, store, _Zones(zone), scheduler: scheduler);

  test('no prompt at home', () async {
    final c = cubit('Africa/Cairo');
    await c.check();
    expect(c.state, isNull);
    await c.close();
  });

  test('switching moves the profile city and rebuilds the alarms', () async {
    final c = cubit('Asia/Dubai');
    await c.check();
    expect(c.state?.candidates.first.id, 'Dubai');
    await c.switchTo(PrayerCities.byId('Dubai'));
    expect(profiles.profile.city, 'Dubai');
    expect(c.state, isNull);
    verify(() => scheduler.rescheduleAll()).called(1);
    await c.check(); // now at "home" in Dubai
    expect(c.state, isNull);
    await c.close();
  });

  test('dismissing is remembered for that trip only', () async {
    final c = cubit('Asia/Dubai');
    await c.check();
    await c.dismiss();
    final again = cubit('Asia/Dubai');
    await again.check();
    expect(again.state, isNull);
    final other = cubit('Asia/Riyadh');
    await other.check();
    expect(other.state, isNotNull);
    for (final x in [c, again, other]) {
      await x.close();
    }
  });

  testWidgets('the card offers the cities of the new zone', (tester) async {
    final c = cubit('Asia/Dubai');
    var refreshed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: TravelPrompt(cubit: c, onCityChanged: () async => refreshed++),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Several Dubai-zone cities: chips + a "pick" button.
    expect(find.byKey(const ValueKey('travel-prompt')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('travel-city-Dubai')));
    await tester.pumpAndSettle();
    expect(profiles.profile.city, 'Dubai');
    expect(refreshed, 1);
    expect(find.byKey(const ValueKey('travel-prompt')), findsNothing);
  });

  test('PrayerPrefsCubit saves the method and the boundary, then reschedules', () async {
    final c = PrayerPrefsCubit(store, scheduler);
    expect(c.state.method, PrayerMethod.egyptian);
    expect(c.state.boundaryHour, 5);
    await c.setMethod(PrayerMethod.ummAlQura);
    await c.setBoundaryHour(4);
    expect(PrayerPrefs(store).method, PrayerMethod.ummAlQura);
    expect(PrayerTimesService.fromStore(store).method, PrayerMethod.ummAlQura);
    expect(PrayerPrefsCubit(store, null).state.boundaryHour, 4);
    verify(() => scheduler.rescheduleAll()).called(2);
    await c.close();
  });
}
