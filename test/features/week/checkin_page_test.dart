import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_page.dart';

class MockProfile extends Mock implements ProfileRepository {}

class MockAreas extends Mock implements AreasRepository {}

class MockRoadmap extends Mock implements RoadmapRepository {}

class MockReviews extends Mock implements ReviewsRepository {}

class MockDays extends Mock implements StatsRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(WeeklyReview(userId: 'u', weekStart: DateTime(2026)));
    DsHaptics.enabled = false;
  });

  testWidgets('walks the 4 steps on a small phone at 130% text and saves', (tester) async {
    final start = DateTime(2026, 12, 6);
    final profile = MockProfile();
    final areas = MockAreas();
    final roadmap = MockRoadmap();
    final reviews = MockReviews();
    final days = MockDays();
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    when(areas.cached)
        .thenReturn(const [Area(id: 'health', nameAr: 'النوم والصحة', sort: 2, phaseStart: 1)]);
    when(roadmap.cachedItems).thenReturn(const [
      RoadmapItem(
        id: 'n',
        areaId: 'health',
        kind: RoadmapKind.week,
        period: 2,
        title: 'نوم الساعة 12:15',
      ),
    ]);
    when(roadmap.cachedProgress).thenReturn({});
    when(() => reviews.cached(any())).thenReturn(null);
    when(() => reviews.refresh(any())).thenAnswer((_) async => null);
    when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
    final logs = [
      DayLog(userId: 'u', date: start, fajr: true, dhuhr: true, quranPages: 3, sleepAt: '01:00'),
    ];
    when(() => days.cachedDays(any(), any())).thenReturn(logs);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);

    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(googleFonts: false),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: CheckinPage(
          cubit: CheckinCubit(
            profile,
            areas,
            roadmap,
            reviews,
            days,
            today: () => DateTime(2026, 12, 11),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 1: numbers.
    expect(find.text(WeekStrings.step1Title), findsOneWidget);
    expect(find.text(WeekStrings.prayersOnTime(2, 30)), findsOneWidget);
    expect(find.text(WeekStrings.sleepAvg('١:٠٠')), findsOneWidget);
    await tester.tap(find.text(WeekStrings.next));
    await tester.pump(const Duration(milliseconds: 300));

    // 2: wins, with a suggestion chip.
    expect(find.text(WeekStrings.step2Title), findsOneWidget);
    await tester.tap(find.text(WeekStrings.fajrDays(1, 6)));
    await tester.pump();
    await tester.tap(find.text(WeekStrings.next));
    await tester.pump(const Duration(milliseconds: 300));

    // 3: what got in the way.
    await tester.tap(find.text(WeekStrings.obstacleChips.first));
    await tester.pump();
    await tester.tap(find.text(WeekStrings.next));
    await tester.pump(const Duration(milliseconds: 300));

    // 4: next week's focus, then finish.
    await tester.tap(find.text('نوم الساعة ١٢:١٥'));
    await tester.pump();
    await tester.tap(find.text(WeekStrings.finish));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(WeekStrings.nextWeekReady(2)), findsOneWidget);
    final saved =
        verify(() => reviews.saveUserReview(captureAny())).captured.single as WeeklyReview;
    expect(saved.wins, WeekStrings.fajrDays(1, 6));
    expect(saved.nextFocus, '• نوم الساعة 12:15');
  });
}
