import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/router/home_shell.dart';
import 'package:yawmi/core/router/quick_log.dart';
import 'package:yawmi/core/router/routes.dart';

/// Same shell + branch layout as the real router, with stub pages so the
/// test needs no DI.
GoRouter _router(QuickLogRegistry registry, PendingQuickLog pending) {
  Widget page(String name) => Scaffold(body: Center(child: Text('page:$name')));
  return GoRouter(
    initialLocation: Routes.today,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) =>
            HomeShell(shell: shell, quickLog: registry, pendingQuickLog: pending),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.today, builder: (_, _) => page('today'))],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.week,
                builder: (_, _) => page('week'),
                routes: [GoRoute(path: 'roadmap', builder: (_, _) => page('roadmap'))],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.money, builder: (_, _) => page('money'))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.progress, builder: (_, _) => page('progress'))],
          ),
        ],
      ),
    ],
  );
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  QuickLogRegistry? registry,
  PendingQuickLog? pending,
}) async {
  // A phone-sized portrait screen.
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = _router(registry ?? QuickLogRegistry(), pending ?? PendingQuickLog());
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      locale: const Locale('ar'),
      builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  test('nav index ↔ branch mapping skips the (+) slot', () {
    expect([0, 1, 2, 3].map(HomeShell.navIndexForBranch), [0, 1, 3, 4]);
    expect([0, 1, 2, 3, 4].map(HomeShell.branchForNavIndex), [0, 1, null, 2, 3]);
  });

  testWidgets('four tabs switch branches', (tester) async {
    await _pump(tester);
    expect(find.text('page:today'), findsOneWidget);

    for (final (label, page) in [
      (S.navWeek, 'week'),
      (S.navMoney, 'money'),
      (S.navProgress, 'progress'),
      (S.navToday, 'today'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('page:$page'), findsOneWidget, reason: label);
    }
  });

  testWidgets('tapping the current tab pops it to its root', (tester) async {
    final router = await _pump(tester);
    await tester.tap(find.text(S.navWeek));
    await tester.pumpAndSettle();
    unawaited(router.push(Routes.roadmap));
    await tester.pumpAndSettle();
    expect(find.text('page:roadmap'), findsOneWidget);

    await tester.tap(find.text(S.navWeek));
    await tester.pumpAndSettle();
    expect(find.text('page:week'), findsOneWidget);
  });

  testWidgets('the plan is pushed over Week: back returns to Week', (tester) async {
    final router = await _pump(tester);
    await tester.tap(find.text(S.navWeek));
    await tester.pumpAndSettle();
    unawaited(router.push(Routes.roadmap));
    await tester.pumpAndSettle();
    expect(find.text('page:roadmap'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('page:week'), findsOneWidget);
  });

  testWidgets('(+) opens the quick-log sheet; a tile runs its handler', (tester) async {
    final registry = QuickLogRegistry();
    final got = <QuickLogRequest>[];
    registry.register(QuickLogKind.expense, (_, r) => got.add(r));
    await _pump(tester, registry: registry);

    await tester.tap(find.byKey(const ValueKey('quick-log-button')));
    await tester.pumpAndSettle();
    expect(find.text(S.quickLogTitle), findsWidgets);
    expect(find.text(S.qlExpense), findsOneWidget);

    await tester.tap(find.text(S.qlExpense));
    await tester.pumpAndSettle();
    expect(got, [const QuickLogRequest(QuickLogKind.expense)]);
    expect(find.text(S.qlExpense), findsNothing, reason: 'sheet closed');
    expect(find.text('page:today'), findsOneWidget, reason: '(+) is not a tab');
  });

  testWidgets('kind without a handler falls back to its tab', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('quick-log-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.qlIncome));
    await tester.pumpAndSettle();
    expect(find.text('page:money'), findsOneWidget);
  });

  testWidgets('a pending deep-link request is opened once the shell shows', (tester) async {
    final registry = QuickLogRegistry();
    final pending = PendingQuickLog()..value = const QuickLogRequest(QuickLogKind.prayer);
    final got = <QuickLogRequest>[];
    registry.register(QuickLogKind.prayer, (_, r) => got.add(r));
    await _pump(tester, registry: registry, pending: pending);

    expect(got, [const QuickLogRequest(QuickLogKind.prayer)]);
    expect(pending.value, isNull);

    // And one arriving while the app is open (onNewIntent).
    pending.value = const QuickLogRequest(QuickLogKind.prayer);
    await tester.pumpAndSettle();
    expect(got, hasLength(2));
  });

  test('registry unregister only removes its own handler', () {
    final registry = QuickLogRegistry();
    final off = registry.register(QuickLogKind.gym, (_, _) {});
    registry.register(QuickLogKind.gym, (_, _) {});
    off();
    expect(registry.hasHandler(QuickLogKind.gym), isTrue);
  });
}
