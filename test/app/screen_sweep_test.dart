import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/router/app_router.dart';
import 'package:yawmi/core/router/quick_log.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/core/time/day_clock.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/demo/data/demo_seeder.dart';
import 'package:yawmi/features/demo/demo_injection.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_repository.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

/// Screen sweep (UX audit wave B): every main routed screen, on the real
/// router with the demo data, at 100 / 130 / 200 % text in light and dark.
/// Fails on any layout exception (RenderFlex overflow etc.) while scrolling
/// the whole screen, and on the Android / labeled tap-target and text
/// contrast guidelines.
///
/// The demo build's DI is reused as-is: seeded cache, fake auth, offline
/// sync, an unreachable Supabase (the test binding answers HTTP with 400,
/// so every refresh fails at once and the screens keep the cache).
const _screens = <String, String>{
  'today': Routes.today,
  'week': Routes.week,
  'money': Routes.money,
  'progress': Routes.progress,
  'roadmap': Routes.roadmap,
  'roadmap-area': '/week/roadmap/area/religion',
  'settings': Routes.settings,
};

const _scales = [1.0, 1.3, 2.0];

void main() {
  late Directory dir;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('daab_sweep');
    final store = LocalStore();
    await store.initForTest(dir.path);
    await DemoSeeder(store).seed();
    configureDependencies(store: store, client: SupabaseClient('http://127.0.0.1:9', 'demo'));
    registerDemoOverrides(sl);
  });

  tearDownAll(() async {
    // Bounded: a singleton's dispose must not hang the run.
    await sl.reset().timeout(const Duration(seconds: 5), onTimeout: () {});
    await Hive.close().timeout(const Duration(seconds: 5), onTimeout: () => const []);
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold a box file open; it is a temp folder.
    }
  });

  for (final MapEntry(key: name, value: location) in _screens.entries) {
    for (final dark in [false, true]) {
      for (final scale in _scales) {
        final mode = dark ? 'dark' : 'light';
        testWidgets('$name · $mode · ${scale}x', (tester) async {
          final semantics = tester.ensureSemantics();
          await _pumpScreen(tester, location, dark: dark, scale: scale);
          expect(tester.takeException(), isNull, reason: '$name at the top');
          expect(find.byType(DsLoading), findsNothing, reason: 'the demo cache paints at once');

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          await _scrollToEnd(tester, name);
          // Unmount so the screen's cubits close and cancel their timers.
          await tester.pumpWidget(const SizedBox.shrink());
          // App-lifetime singletons: Today's cubit keeps the day clock armed
          // (a timer to the next midnight). Fresh ones for the next test.
          unawaited(
            Future.sync(
              () => sl.resetLazySingleton<TodayCubit>(disposingFunction: (c) => c.close()),
            ),
          );
          unawaited(Future.sync(() => sl.resetLazySingleton<DayClock>()));
          await tester.pump(const Duration(seconds: 1));
          semantics.dispose();
        });
      }
    }
  }
}

Future<void> _pumpScreen(
  WidgetTester tester,
  String location, {
  required bool dark,
  required double scale,
}) async {
  // A common phone: 412 × 915 dp.
  tester.view
    ..physicalSize = const Size(1236, 2745)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = buildRouter(
    auth: sl<AuthRepository>(),
    onboarding: sl<OnboardingRepository>(),
    quickLog: sl<QuickLogRegistry>(),
    pendingQuickLog: sl<PendingQuickLog>(),
    initialLocation: location,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  );
  // No pumpAndSettle: Today has a ticking clock and looping animations.
  await _settle(tester);
  expect(GoRouter.of(tester.element(find.byType(Navigator).first)).state.uri.path, isNotEmpty);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Drags the screen's main (vertical) list to its end, a screen at a time,
/// checking for layout exceptions after every step.
Future<void> _scrollToEnd(WidgetTester tester, String name) async {
  final lists = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  );
  if (lists.evaluate().isEmpty) return;
  // The last vertical Scrollable is the innermost screen body.
  final list = lists.last;
  final state = tester.state<ScrollableState>(list);
  for (var i = 0; i < 40; i++) {
    final before = state.position.pixels;
    await tester.drag(list, const Offset(0, -500), warnIfMissed: false);
    await _settle(tester);
    expect(tester.takeException(), isNull, reason: '$name after scrolling to $before');
    if (state.position.pixels == before) break;
  }
}
