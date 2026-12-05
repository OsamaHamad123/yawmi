import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/tasks_repository.dart';
import 'package:yawmi/features/week/presentation/week_cubit.dart';
import 'package:yawmi/features/week/presentation/week_page.dart';

class MockProfile extends Mock implements ProfileRepository {}

class MockAreas extends Mock implements AreasRepository {}

class MockRoadmap extends Mock implements RoadmapRepository {}

class MockTasks extends Mock implements TasksRepository {}

class MockReviews extends Mock implements ReviewsRepository {}

class MockDays extends Mock implements StatsRepository {}

final start = DateTime(2026, 12, 6);
const religion = Area(id: 'religion', nameAr: 'الدين والروح', sort: 1, phaseStart: 1);
const english = Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2);
const prayersItem = RoadmapItem(
  id: 'i1',
  areaId: 'religion',
  kind: RoadmapKind.week,
  period: 1,
  sort: 1,
  title: 'الصلوات الخمس في الوقت (الحد الأدنى)',
  how: 'اضبط 5 منبهات',
  doneCriteria: '5 صلوات مسجلة كل يوم',
);
const manualItem = RoadmapItem(
  id: 'i2',
  areaId: 'religion',
  kind: RoadmapKind.week,
  period: 1,
  sort: 9,
  title: 'بند يدوي بدون مقياس',
);

Task _task(String id, {TaskSource source = TaskSource.user}) => Task(
  id: id,
  userId: 'u',
  areaId: 'religion',
  weekStart: start,
  title: 'مهمة $id',
  source: source,
  createdAt: start,
);

late MockRoadmap roadmap;
late MockTasks tasks;

void _register({required DateTime today, required DateTime now}) {
  final profile = MockProfile();
  final areas = MockAreas();
  roadmap = MockRoadmap();
  tasks = MockTasks();
  final reviews = MockReviews();
  final days = MockDays();
  final p = Profile(userId: 'u', programStart: start);
  final list = [prayersItem, manualItem];
  when(profile.current).thenReturn(p);
  when(profile.refresh).thenAnswer((_) async => p);
  when(areas.cached).thenReturn([religion, english]);
  when(areas.refresh).thenAnswer((_) async => [religion, english]);
  when(roadmap.cachedItems).thenReturn(list);
  when(roadmap.refreshItems).thenAnswer((_) async => list);
  when(roadmap.cachedProgress).thenReturn({});
  when(roadmap.refreshProgress).thenAnswer((_) async => {});
  when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
  when(() => roadmap.setStatus(any(), any())).thenAnswer((_) async {});
  final taskList = [_task('a', source: TaskSource.claude), _task('b')];
  when(() => tasks.cachedForWeek(any())).thenReturn(taskList);
  when(() => tasks.refreshForWeek(any())).thenAnswer((_) async => taskList);
  when(() => tasks.changes).thenAnswer((_) => const Stream.empty());
  when(() => tasks.delete(any())).thenAnswer((_) async {});
  when(() => tasks.restore(any())).thenAnswer((_) async {});
  when(() => reviews.cached(any())).thenReturn(null);
  when(() => reviews.refresh(any())).thenAnswer((_) async => null);
  final logs = [
    DayLog(userId: 'u', date: start, fajr: true, dhuhr: true, asr: true, maghrib: true, isha: true),
  ];
  when(() => days.cachedDays(any(), any())).thenReturn(logs);
  when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);
  sl.registerFactory<WeekCubit>(
    () => WeekCubit(
      profile,
      areas,
      roadmap,
      tasks,
      reviews,
      days,
      today: () => today,
      now: () => now,
    ),
  );
}

/// A small phone (360×640dp) with the text scaled to 130%, in RTL.
Future<void> _pump(WidgetTester tester) async {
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
      home: const WeekPage(),
    ),
  );
  // Never pumpAndSettle here: DsLoading animates forever on the first frame.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() {
    registerFallbackValue(ItemStatus.todo);
    registerFallbackValue(_task('fallback'));
    registerFallbackValue(DateTime(2026));
    DsHaptics.enabled = false;
  });
  tearDown(sl.reset);

  testWidgets('week 1 on a Friday: header, metric, check-in card, status, tasks + undo', (
    tester,
  ) async {
    _register(today: DateTime(2026, 12, 11), now: DateTime(2026, 12, 11, 10));
    await _pump(tester);

    expect(find.text(WeekStrings.weekN(1)), findsOneWidget);
    expect(find.text(WeekStrings.doneOf(0, 4)), findsOneWidget); // 2 items + 2 tasks
    expect(find.text(WeekStrings.checkinCardTitle), findsOneWidget);
    expect(find.text(WeekStrings.metricPrayers(5, 35)), findsOneWidget);
    expect(find.text(WeekStrings.laterAreas(1)), findsNothing); // below the fold

    // Expand the item → how + done criteria (digits converted).
    final title = find.textContaining('الصلوات الخمس');
    await tester.ensureVisible(title);
    await tester.pump();
    await tester.tap(title);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(RoadmapStrings.how), findsOneWidget);
    expect(find.text('اضبط ٥ منبهات'), findsOneWidget);

    // Cycle the manual item's status.
    final pill = find.text(RoadmapStrings.statusTodo).last;
    await tester.ensureVisible(pill);
    await tester.pump();
    await tester.tap(pill);
    await tester.pump(const Duration(milliseconds: 300));
    verify(() => roadmap.setStatus('i2', ItemStatus.doing)).called(1);

    // Free tasks: Claude's task is labeled; swipe deletes with undo.
    final taskB = find.text('مهمة b');
    await tester.scrollUntilVisible(taskB, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text(WeekStrings.laterAreas(1)), findsOneWidget);
    expect(find.textContaining(WeekStrings.fromClaude), findsOneWidget);
    await tester.ensureVisible(taskB);
    await tester.pump();
    await tester.drag(taskB, const Offset(300, 0));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('مهمة b'), findsNothing);
    verify(() => tasks.delete('b')).called(1);
    await tester.pump(const Duration(milliseconds: 500));
    // Let the snackbar finish sliding in before tapping its action.
    await tester.tap(find.text(S.undo));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('مهمة b'), findsOneWidget);
    verify(() => tasks.restore(any())).called(1);
  });

  testWidgets('before the start: calm preview, no ring, no metrics, read-only status', (
    tester,
  ) async {
    _register(today: DateTime(2026, 12, 3), now: DateTime(2026, 12, 4, 10));
    await _pump(tester);

    expect(find.text(WeekStrings.previewWeek(1)), findsOneWidget);
    expect(find.text(WeekStrings.startsOn(start)), findsOneWidget);
    expect(find.byType(DsProgressRing), findsNothing);
    expect(find.text(WeekStrings.checkinCardTitle), findsNothing); // Friday, but not started
    expect(find.text(WeekStrings.metricPrayers(5, 35)), findsNothing);

    await tester.tap(find.text(RoadmapStrings.statusTodo).first);
    await tester.pump();
    verifyNever(() => roadmap.setStatus(any(), any()));
  });
}
