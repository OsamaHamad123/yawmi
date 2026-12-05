import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/features/notifications/domain/notification_permission.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_repository.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_targets.dart';
import 'package:yawmi/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:yawmi/features/onboarding/presentation/onboarding_page.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';

class _Profiles extends Mock implements ProfileRepository {}

class _Scheduler extends Mock implements NotificationScheduler {}

/// In-memory stores: real Hive I/O never completes inside testWidgets'
/// fake-async zone (the Hive-backed versions are covered by the cubit test).
class _MemRepo implements OnboardingRepository {
  bool done = false;
  OnboardingProgress? progress;
  final _changes = StreamController<bool>.broadcast();

  @override
  bool get isDone => done;
  @override
  Stream<bool> get doneChanges => _changes.stream;
  @override
  OnboardingProgress? loadProgress() => progress;
  @override
  Future<void> saveProgress(OnboardingProgress p) async => progress = p;
  @override
  Future<void> markDone() async {
    done = true;
    _changes.add(true);
  }
}

class _MemPrefs implements OnboardingPrefs {
  OnboardingTargets targets = const OnboardingTargets();
  @override
  OnboardingTargets read() => targets;
  @override
  Future<void> save(OnboardingTargets t) async => targets = t;
}

void main() {
  testWidgets('walks every step in RTL and finishes', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final profiles = _Profiles();
    final scheduler = _Scheduler();
    when(profiles.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    when(scheduler.permissionStatus).thenAnswer((_) async => NotificationPermissionStatus.denied);
    when(scheduler.requestPermission).thenAnswer((_) async => false);
    when(scheduler.rescheduleAll).thenAnswer((_) async {});
    final repo = _MemRepo();
    final cubit = OnboardingCubit(
      repo: repo,
      prefs: _MemPrefs(),
      profiles: profiles,
      scheduler: scheduler,
      clock: FunctionClock(() => DateTime(2026, 12, 5, 9)),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: BlocProvider.value(value: cubit, child: const OnboardingView()),
      ),
    );

    expect(find.text(OnboardingStrings.welcomeTagline), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(OnboardingView))), TextDirection.rtl);

    Future<void> tapPrimary(String label) async {
      await tester.tap(find.widgetWithText(FilledButton, label));
      await tester.pumpAndSettle();
    }

    await tapPrimary(OnboardingStrings.welcomeCta);
    expect(find.text(OnboardingStrings.startTitle), findsOneWidget);
    await tapPrimary(OnboardingStrings.next);
    expect(find.text(OnboardingStrings.cityTitle), findsOneWidget);
    await tapPrimary(OnboardingStrings.next);
    expect(find.text(OnboardingStrings.targetsTitle), findsOneWidget);
    await tapPrimary(OnboardingStrings.next);
    expect(find.text(OnboardingStrings.notifTitle), findsOneWidget);
    expect(find.text(OnboardingStrings.notifNotNow), findsOneWidget);
    await tapPrimary(OnboardingStrings.notifEnable);
    expect(find.text(OnboardingStrings.doneTitle), findsOneWidget);
    expect(find.text(OnboardingStrings.notifDenied), findsOneWidget);
    expect(find.text(OnboardingStrings.skip), findsNothing);

    await tapPrimary(OnboardingStrings.doneCta);
    expect(repo.isDone, isTrue);
    expect(cubit.state.step, OnboardingStep.done);
  });
}
