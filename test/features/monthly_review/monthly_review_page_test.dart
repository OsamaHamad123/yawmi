import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review.dart';
import 'package:yawmi/features/monthly_review/presentation/monthly_review_cubit.dart';
import 'package:yawmi/features/monthly_review/presentation/monthly_review_entry.dart';
import 'package:yawmi/features/monthly_review/presentation/monthly_review_page.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';

import 'fake_monthly_review_repository.dart';

class _Areas extends Mock implements AreasRepository {}

class _Profile extends Mock implements ProfileRepository {}

class _Days extends Mock implements StatsRepository {}

Future<void> _pump(WidgetTester tester, Widget home, {ThemeData? theme}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final today = DateTime(2026, 12, 25);
  late FakeMonthlyReviewRepository repo;
  late MonthlyReviewCubit cubit;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = FakeMonthlyReviewRepository();
    final areas = _Areas();
    final profile = _Profile();
    final days = _Days();
    when(areas.cached).thenReturn(const [
      Area(id: 'religion', nameAr: 'الدين والروح', sort: 1, phaseStart: 1),
      Area(id: 'health', nameAr: 'النوم والصحة', sort: 2, phaseStart: 1),
    ]);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    final logs = [
      DayLog(userId: 'u', date: DateTime(2026, 12, 7), fajr: true, dhuhr: true, quranPages: 5),
    ];
    when(() => days.cachedDays(any(), any())).thenReturn(logs);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);
    cubit = MonthlyReviewCubit(repo, areas, profile, days, today: () => today);
  });

  testWidgets('small phone, 130% text, RTL: numbers, rate, write, save', (tester) async {
    await _pump(tester, MonthlyReviewPage(cubit: cubit));
    expect(find.text(MonthlyReviewStrings.title(DateTime(2026, 12))), findsOneWidget);
    expect(find.text(MonthlyReviewStrings.numbers), findsOneWidget);
    expect(find.text(MonthlyReviewStrings.prayers(2, 20 * 5)), findsOneWidget);
    expect(tester.takeException(), isNull);

    final health = find.byKey(const ValueKey('rate-health'));
    await tester.scrollUntilVisible(health, 200, scrollable: find.byType(Scrollable).first);
    final seven = find.descendant(of: health, matching: find.text(arNum(7)));
    await tester.ensureVisible(seven);
    await tester.pumpAndSettle();
    await tester.tap(seven);
    await tester.pump();

    final best = find.widgetWithText(TextField, MonthlyReviewStrings.bestHint);
    await tester.scrollUntilVisible(best, 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(best, 'الفجر بالجماعة');
    await tester.pump();

    final save = find.text(MonthlyReviewStrings.save);
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final saved = repo.reviews['2026-12-01']!;
    expect(saved.ratings, {'health': 7});
    expect(saved.best, 'الفجر بالجماعة');
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });

  testWidgets('archive lists saved months (dark theme)', (tester) async {
    repo.reviews['2026-12-01'] = MonthlyReview(
      userId: 'u',
      month: DateTime(2026, 12),
      ratings: const {'religion': 8, 'health': 6},
      oneChange: 'نوم أبكر',
    );
    await _pump(tester, MonthlyReviewPage(cubit: cubit), theme: AppTheme.dark());
    await tester.tap(find.bySemanticsLabel(MonthlyReviewStrings.archive));
    await tester.pumpAndSettle();
    expect(find.text(MonthlyReviewStrings.monthYear(DateTime(2026, 12))), findsOneWidget);
    expect(find.text(MonthlyReviewStrings.average(7)), findsOneWidget);
    expect(find.text('نوم أبكر'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });

  testWidgets('entry: prompt only in the last-Friday window until saved', (tester) async {
    Widget entries(DateTime day) => Scaffold(
      body: Column(
        children: [
          MonthlyReviewEntry(promptOnly: true, repository: repo, today: () => day),
          MonthlyReviewEntry(repository: repo, today: () => day),
        ],
      ),
    );
    await _pump(tester, entries(DateTime(2026, 12, 20)));
    expect(find.byKey(const ValueKey('monthly-review-due')), findsNothing);
    expect(find.byKey(const ValueKey('monthly-review-row')), findsOneWidget);

    await _pump(tester, entries(today));
    expect(find.byKey(const ValueKey('monthly-review-due')), findsOneWidget);

    await repo.save(
      MonthlyReview(userId: 'u', month: DateTime(2026, 12), ratings: const {'health': 5}),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('monthly-review-due')), findsNothing);
    expect(find.text(MonthlyReviewStrings.entryDone(DateTime(2026, 12))), findsOneWidget);
    await tester.runAsync(cubit.close);
  });
}
