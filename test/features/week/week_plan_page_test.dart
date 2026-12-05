import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_cubit.dart';
import 'package:yawmi/features/week/presentation/checkin/checkin_page.dart';
import 'package:yawmi/features/week/presentation/week_cubit.dart';
import 'package:yawmi/features/week/presentation/week_page.dart';

import 'checkin_page_test.dart' show MockAreas, MockDays, MockProfile, MockReviews, MockRoadmap;
import 'fake_week_plan_repos.dart';

final start = DateTime(2026, 12, 6);
final next = DateTime(2026, 12, 13);
const health = Area(id: 'health', nameAr: 'النوم والصحة', sort: 2, phaseStart: 1);

RoadmapItem item(String id, int period, String title) =>
    RoadmapItem(id: id, areaId: 'health', kind: RoadmapKind.week, period: period, title: title);

final items = [
  item('w1', 1, 'نوم قبل الساعة ١٢'),
  item('w2', 1, 'قاعدة القهوة'),
  item('n1', 2, 'مشي ٢٠ دقيقة'),
  item('n2', 2, 'ماء ٨ أكواب'),
];

Task task(String id, String title, {TaskSource source = TaskSource.user}) => Task(
  id: id,
  userId: 'u',
  weekStart: start,
  title: title,
  source: source,
  createdAt: DateTime(2026, 12, 6, 9).add(Duration(minutes: id.codeUnitAt(0))),
);

late MockProfile profile;
late MockAreas areas;
late MockRoadmap roadmap;
late MockReviews reviews;
late MockDays days;
late FakeTasksRepository tasks;
late FakeWeekFocusRepository plans;

void _mocks() {
  profile = MockProfile();
  areas = MockAreas();
  roadmap = MockRoadmap();
  reviews = MockReviews();
  days = MockDays();
  plans = FakeWeekFocusRepository();
  tasks = FakeTasksRepository([
    task('a', 'كلّم المحاسب', source: TaskSource.claude),
    task('b', 'رتّب المكتب'),
  ]);
  final p = Profile(userId: 'u', programStart: start);
  when(profile.current).thenReturn(p);
  when(profile.refresh).thenAnswer((_) async => p);
  when(areas.cached).thenReturn(const [health]);
  when(areas.refresh).thenAnswer((_) async => const [health]);
  when(roadmap.cachedItems).thenReturn(items);
  when(roadmap.refreshItems).thenAnswer((_) async => items);
  when(roadmap.cachedProgress).thenReturn({});
  when(roadmap.refreshProgress).thenAnswer((_) async => {});
  when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
  when(() => reviews.cached(any())).thenReturn(null);
  when(() => reviews.refresh(any())).thenAnswer((_) async => null);
  when(() => reviews.saveUserReview(any())).thenAnswer((_) async {});
  when(() => days.cachedDays(any(), any())).thenReturn(const []);
  when(() => days.refreshDays(any(), any())).thenAnswer((_) async => []);
}

/// A small phone (360×640dp) with the text scaled to 130%, in RTL.
Future<void> _pump(WidgetTester tester, Widget home) async {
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
      home: home,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(WeeklyReview(userId: 'u', weekStart: DateTime(2026)));
    DsHaptics.enabled = false;
  });
  setUp(_mocks);
  tearDown(() async {
    await sl.reset();
    await tasks.dispose();
  });

  testWidgets('Week: focus on top; a task moves to next week with undo', (tester) async {
    await plans.save(start, ['w2']);
    sl.registerFactory<WeekCubit>(
      () => WeekCubit(
        profile,
        areas,
        roadmap,
        tasks,
        reviews,
        days,
        focus: plans,
        today: () => DateTime(2026, 12, 8),
        now: () => DateTime(2026, 12, 8, 10),
      ),
    );
    await _pump(tester, const WeekPage());

    expect(find.text(WeekPlanStrings.focusTitle), findsOneWidget);
    expect(find.text(WeekPlanStrings.focusDone(0, 1)), findsOneWidget);
    // In the focus card and in its area group.
    expect(find.text('قاعدة القهوة'), findsNWidgets(2));
    final focusTop = tester.getTopLeft(find.text(WeekPlanStrings.focusTitle)).dy;
    expect(focusTop, lessThan(tester.getTopLeft(find.text(health.nameAr)).dy));

    final move = find.byKey(const ValueKey('move-b'));
    await tester.scrollUntilVisible(move, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(move);
    await tester.pump();
    // Claude's task keeps its subtle label.
    expect(find.textContaining(WeekStrings.fromClaude), findsOneWidget);
    await tester.tap(move);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('رتّب المكتب'), findsNothing);
    expect(tasks.tasks['b']!.weekStart, next);
    expect(find.text(WeekPlanStrings.movedToNext), findsOneWidget);

    await tester.tap(find.text(S.undo));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('رتّب المكتب'), findsOneWidget);
    expect(tasks.tasks['b']!.weekStart, start);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Check-in: pick the focus, carry a task, finish (small phone, 130%)', (tester) async {
    final cubit = CheckinCubit(
      profile,
      areas,
      roadmap,
      reviews,
      days,
      plan: plans,
      tasks: tasks,
      today: () => DateTime(2026, 12, 11),
    );
    await _pump(tester, CheckinPage(cubit: cubit));

    // numbers, wins, obstacles, focus, carry-over.
    expect(find.text(WeekStrings.stepOf(1, 5)), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(WeekStrings.next));
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.text(WeekPlanStrings.focusNote), findsOneWidget);
    await tester.tap(find.text('مشي ٢٠ دقيقة'));
    await tester.tap(find.text('ماء ٨ أكواب'));
    await tester.pump();
    await tester.tap(find.text(WeekStrings.next));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(WeekPlanStrings.carryTitle), findsOneWidget);
    expect(find.text(WeeklyLogStrings.skip), findsNothing); // last step: finish
    await tester.tap(find.text('رتّب المكتب'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(WeekStrings.finish));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(WeekStrings.nextWeekReady(2)), findsOneWidget);
    expect(plans.cached(next)!.focusItemIds, ['n1', 'n2']);
    expect(tasks.tasks['b']!.weekStart, next);
    expect(tasks.tasks['a']!.weekStart, start);
    await tester.runAsync(cubit.close);
  });
}
