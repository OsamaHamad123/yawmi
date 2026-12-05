import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_page.dart';

import '../weekly_log/fake_weekly_log_repository.dart';
import 'checkin_page_test.dart' show MockAreas, MockDays, MockProfile, MockReviews, MockRoadmap;

/// K1 / K5 / G3: the optional steps of the check-in, on the same small
/// phone at 130% text as checkin_page_test.dart (kept in its own file so
/// other check-in steps can extend that one without conflicts).
void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(WeeklyReview(userId: 'u', weekStart: DateTime(2026)));
    DsHaptics.enabled = false;
  });

  late FakeWeeklyLogRepository log;

  Future<void> pumpCheckin(WidgetTester tester, {required List<Area> areas}) async {
    final profile = MockProfile();
    final areasRepo = MockAreas();
    final roadmap = MockRoadmap();
    final reviews = MockReviews();
    final days = MockDays();
    log = FakeWeeklyLogRepository();
    addTearDown(log.dispose);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    when(areasRepo.cached).thenReturn(areas);
    when(roadmap.cachedItems).thenReturn(const []);
    when(roadmap.cachedProgress).thenReturn({});
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
    when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
    when(() => days.cachedDays(any(), any())).thenReturn(const []);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => []);

    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: CheckinPage(
          cubit: CheckinCubit(
            profile,
            areasRepo,
            roadmap,
            reviews,
            days,
            log: log,
            // Friday 1 Jan 2027: first Friday of the month (body step).
            today: () => DateTime(2027),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder field(String key) =>
      find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(TextField));

  testWidgets('first Friday: 3 wins, counters, a skipped body step; all saved', (tester) async {
    await pumpCheckin(
      tester,
      areas: const [
        Area(id: 'business', nameAr: 'الشغل والبزنس', sort: 5, phaseStart: 1),
        Area(id: 'content', nameAr: 'الهوية والمحتوى', sort: 10, phaseStart: 1),
      ],
    );
    expect(find.text(WeekStrings.stepOf(1, 6)), findsOneWidget);
    await tapButton(tester, WeekStrings.next);

    // Wins: three one-line fields.
    expect(find.byType(TextField), findsNWidgets(3));
    await tester.enterText(find.byType(TextField).first, 'بعت أول عرض');
    await tester.enterText(find.byType(TextField).at(1), 'صحيت للفجر');
    await tapButton(tester, WeekStrings.next);

    // Counters: "skip" until something is typed.
    expect(find.text(WeeklyLogStrings.countersTitle), findsOneWidget);
    expect(find.text(WeeklyLogStrings.skip), findsOneWidget);
    await tester.enterText(field('business.offers'), '٣');
    await tester.pump();
    expect(find.text(WeeklyLogStrings.skip), findsNothing);
    await tapButton(tester, WeekStrings.next);

    // Body: nothing typed, skipped.
    expect(find.text(WeeklyLogStrings.bodyTitle), findsOneWidget);
    await tapButton(tester, WeeklyLogStrings.skip);

    await tapButton(tester, WeekStrings.next); // what got in the way
    await tester.tap(find.text(WeekStrings.finish));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(WeekStrings.nextWeekReady(5)), findsOneWidget);
    expect(log.wins.map((w) => w.text), ['بعت أول عرض', 'صحيت للفجر']);
    expect(log.counters.values.single.counts, {'offers': 3});
    expect(log.body, isEmpty);
  });

  testWidgets('body step: weight, waist and energy fit and save', (tester) async {
    await pumpCheckin(tester, areas: const []); // no counters step
    expect(find.text(WeekStrings.stepOf(1, 5)), findsOneWidget);
    await tapButton(tester, WeekStrings.next);
    await tapButton(tester, WeekStrings.next); // wins, empty

    expect(find.text(WeeklyLogStrings.bodyTitle), findsOneWidget);
    await tester.enterText(field('body.weight'), '٨٢٫٥');
    await tester.enterText(field('body.waist'), '94');
    await tester.tap(find.text('٧'));
    await tester.pump();
    await tapButton(tester, WeekStrings.next);
    await tapButton(tester, WeekStrings.next);
    await tester.tap(find.text(WeekStrings.finish));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final body = log.body['2027-01-01']!;
    expect((body.weightKg, body.waistCm, body.energy), (82.5, 94.0, 7));
    expect(log.wins, isEmpty);
  });
}
