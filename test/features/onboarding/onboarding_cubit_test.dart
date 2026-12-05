import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/features/notifications/domain/notification_permission.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/onboarding/data/local_onboarding_repository.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_repository.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_targets.dart';
import 'package:yawmi/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';

class _Profiles extends Mock implements ProfileRepository {}

class _Scheduler extends Mock implements NotificationScheduler {}

void main() {
  late Directory dir;
  late LocalStore store;
  late LocalOnboardingRepository repo;
  late LocalOnboardingPrefs prefs;
  late _Profiles profiles;
  late _Scheduler scheduler;
  var profile = Profile(userId: 'u1', programStart: DateTime(2026, 12, 6));

  // Saturday 2026-12-05.
  final clock = FunctionClock(() => DateTime(2026, 12, 5, 10));

  OnboardingCubit build() => OnboardingCubit(
        repo: repo,
        prefs: prefs,
        profiles: profiles,
        scheduler: scheduler,
        clock: clock,
      );

  setUpAll(() async {
    registerFallbackValue(profile);
    dir = Directory.systemTemp.createTempSync('yawmi_onboarding_');
    store = LocalStore();
    await store.initForTest(dir.path);
  });

  tearDownAll(() async {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    await store.clear('meta');
    await store.clear('settings');
    repo = LocalOnboardingRepository(store);
    prefs = LocalOnboardingPrefs(store);
    profile = Profile(userId: 'u1', programStart: DateTime(2026, 12, 6));
    profiles = _Profiles();
    scheduler = _Scheduler();
    when(() => profiles.current()).thenAnswer((_) => profile);
    when(() => profiles.update(any())).thenAnswer((i) async {
      return profile = i.positionalArguments.first as Profile;
    });
    when(() => scheduler.permissionStatus())
        .thenAnswer((_) async => NotificationPermissionStatus.denied);
    when(() => scheduler.requestPermission()).thenAnswer((_) async => true);
    when(() => scheduler.rescheduleAll()).thenAnswer((_) async {});
  });

  test('starts at welcome with profile defaults', () async {
    final cubit = build();
    expect(cubit.state.step, OnboardingStep.welcome);
    expect(cubit.state.programStart, DateTime(2026, 12, 6));
    expect(cubit.state.cityId, 'Cairo');
    expect(cubit.state.targets, const OnboardingTargets());
    expect(repo.isDone, isFalse);
    await cubit.close();
  });

  test('Sunday choices from a Saturday: tomorrow and the week after', () async {
    final cubit = build();
    expect(cubit.sundayChoices, [DateTime(2026, 12, 6), DateTime(2026, 12, 13)]);
    expect(cubit.preview, (week: 1, phase: 1));
    await cubit.close();
  });

  test('a non-Sunday start snaps back to its Sunday', () async {
    final cubit = build();
    await cubit.setProgramStart(DateTime(2026, 12, 16)); // Wednesday
    expect(cubit.state.programStart, DateTime(2026, 12, 13));
    await cubit.close();
  });

  test('next/back walk the steps; back is a no-op on the first step', () async {
    final cubit = build();
    await cubit.back();
    expect(cubit.state.step, OnboardingStep.welcome);
    await cubit.next();
    await cubit.next();
    expect(cubit.state.step, OnboardingStep.city);
    await cubit.back();
    expect(cubit.state.step, OnboardingStep.programStart);
    await cubit.close();
  });

  test('resumes where it was left, with the choices made', () async {
    final first = build();
    await first.next(); // programStart
    await first.setProgramStart(DateTime(2026, 12, 13));
    await first.next(); // city
    await first.setCity('Alexandria');
    await first.close();

    final resumed = build();
    expect(resumed.state.step, OnboardingStep.city);
    expect(resumed.state.programStart, DateTime(2026, 12, 13));
    expect(resumed.state.cityId, 'Alexandria');
    await resumed.close();
  });

  test('full flow saves profile + targets, then finish marks done', () async {
    final cubit = build();
    final doneEvents = <bool>[];
    final sub = repo.doneChanges.listen(doneEvents.add);

    await cubit.next(); // programStart
    await cubit.setProgramStart(DateTime(2026, 12, 13));
    await cubit.next(); // city
    await cubit.setCity('Giza');
    await cubit.next(); // targets
    await cubit.setTargets(const OnboardingTargets(quranPagesPerDay: 10, gymDaysPerWeek: 4));
    await cubit.next(); // notifications
    expect(cubit.state.step, OnboardingStep.notifications);

    await cubit.enableNotifications();
    verify(() => scheduler.requestPermission()).called(1);
    expect(cubit.state.permission, NotificationPermissionStatus.granted);
    expect(cubit.state.step, OnboardingStep.done);

    // Profile written once, with both choices; targets stored; reminders moved.
    final saved = verify(() => profiles.update(captureAny())).captured.single as Profile;
    expect(saved.programStart, DateTime(2026, 12, 13));
    expect(saved.city, 'Giza');
    expect(prefs.read().quranPagesPerDay, 10);
    expect(prefs.read().gymDaysPerWeek, 4);
    verify(() => scheduler.rescheduleAll()).called(1);
    expect(repo.isDone, isFalse, reason: 'done only after the last button');

    await cubit.finish();
    await Future<void>.delayed(Duration.zero);
    expect(repo.isDone, isTrue);
    expect(doneEvents, [true]);
    expect(repo.loadProgress(), isNull, reason: 'draft dropped');
    await sub.cancel();
    await cubit.close();
  });

  test('"not now" moves on without asking the OS', () async {
    final cubit = build();
    for (var i = 0; i < 4; i++) {
      await cubit.next();
    }
    expect(cubit.state.step, OnboardingStep.notifications);
    await cubit.next();
    expect(cubit.state.step, OnboardingStep.done);
    verifyNever(() => scheduler.requestPermission());
    await cubit.close();
  });

  test('unchanged profile is not re-written', () async {
    final cubit = build();
    for (var i = 0; i < 5; i++) {
      await cubit.next();
    }
    verifyNever(() => profiles.update(any()));
    await cubit.close();
  });

  test('a failing profile save still reaches done, flagged', () async {
    when(() => profiles.update(any())).thenThrow(Exception('offline'));
    final cubit = build();
    await cubit.next();
    await cubit.setProgramStart(DateTime(2026, 12, 13));
    for (var i = 0; i < 4; i++) {
      await cubit.next();
    }
    expect(cubit.state.step, OnboardingStep.done);
    expect(cubit.state.saveFailed, isTrue);
    await cubit.close();
  });

  test('skip marks done from any step', () async {
    final cubit = build();
    await cubit.next();
    await cubit.skip();
    expect(repo.isDone, isTrue);
    verifyNever(() => profiles.update(any()));
    await cubit.close();
  });

  test('done flag lives in meta, so it survives the sign-out wipe', () async {
    await repo.markDone();
    await store.clearAll(keep: LocalStore.syncBoxes);
    expect(LocalOnboardingRepository(store).isDone, isTrue);
  });

  test('targets clamp to sane ranges and round-trip JSON', () {
    const t = OnboardingTargets();
    expect(t.copyWith(quranPagesPerDay: 0).quranPagesPerDay, 1);
    expect(t.copyWith(gymDaysPerWeek: 9).gymDaysPerWeek, 7);
    expect(t.copyWith(sleepMinutes: 24 * 60 + 30).sleepMinutes, 30);
    final custom = t.copyWith(quranPagesPerDay: 12, sleepMinutes: 90);
    expect(OnboardingTargets.fromJson(custom.toJson()), custom);
  });

  test('unreadable saved progress starts over', () {
    expect(OnboardingProgress.tryFromJson({'step': 'bogus'}), isNull);
    expect(OnboardingProgress.tryFromJson(null), isNull);
  });
}
