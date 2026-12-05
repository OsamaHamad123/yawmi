import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/roadmap/presentation/roadmap_area_page.dart';
import 'package:yawmi/features/roadmap/presentation/roadmap_cubit.dart';
import 'package:yawmi/features/roadmap/presentation/roadmap_page.dart';
import 'package:yawmi/features/roadmap/presentation/widgets/plan_item_row.dart';

class MockProfile extends Mock implements ProfileRepository {}

class MockAreas extends Mock implements AreasRepository {}

class MockRoadmap extends Mock implements RoadmapRepository {}

final start = DateTime(2026, 12, 6);
const areaList = [
  Area(id: 'religion', nameAr: 'الدين والروح', sort: 1, phaseStart: 1),
  Area(id: 'health', nameAr: 'النوم والصحة', sort: 2, phaseStart: 1),
  Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2),
  Area(id: 'tech', nameAr: 'المهارات التقنية', sort: 7, phaseStart: 3),
];

RoadmapItem item(String id, String area, RoadmapKind kind, int? period) =>
    RoadmapItem(id: id, areaId: area, kind: kind, period: period, title: 'بند $id', how: 'كيف $id');

final items = [
  item('r1a', 'religion', RoadmapKind.week, 1),
  item('r1b', 'religion', RoadmapKind.week, 1),
  item('r2', 'religion', RoadmapKind.week, 2),
  item('r3', 'religion', RoadmapKind.week, 3),
  item('rm4', 'religion', RoadmapKind.month, 4),
  item('rms', 'religion', RoadmapKind.milestone, null),
  item('h2', 'health', RoadmapKind.week, 2),
  item('e5', 'english', RoadmapKind.week, 5),
];

late MockRoadmap roadmap;

void _register(DateTime today) {
  final profile = MockProfile();
  final areas = MockAreas();
  roadmap = MockRoadmap();
  final p = Profile(userId: 'u', programStart: start);
  when(profile.current).thenReturn(p);
  when(profile.refresh).thenAnswer((_) async => p);
  when(areas.cached).thenReturn(areaList);
  when(areas.refresh).thenAnswer((_) async => areaList);
  when(roadmap.cachedItems).thenReturn(items);
  when(roadmap.refreshItems).thenAnswer((_) async => items);
  when(roadmap.cachedProgress).thenReturn({'r1a': ItemStatus.done, 'r2': ItemStatus.done});
  when(roadmap.refreshProgress).thenAnswer((_) async => {});
  when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
  when(() => roadmap.setStatus(any(), any())).thenAnswer((_) async {});
  sl.registerFactory<RoadmapCubit>(() => RoadmapCubit(profile, areas, roadmap, today: () => today));
}

Future<void> _pump(WidgetTester tester, Widget page) async {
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
      home: page,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() {
    registerFallbackValue(ItemStatus.todo);
    DsHaptics.enabled = false;
  });
  tearDown(sl.reset);

  testWidgets('journey: header, next step per active area, later phases folded, «أنت هنا»', (
    tester,
  ) async {
    _register(DateTime(2026, 12, 14)); // week 2
    await _pump(tester, const RoadmapPage());

    expect(find.text(S.week(2)), findsOneWidget);
    // Religion: week 2 is done (r2) → the next one, not "now".
    expect(find.text('${RoadmapStrings.stepNext}: ${planDigits('بند r3')}'), findsOneWidget);
    expect(find.text('${RoadmapStrings.milestone}: ${planDigits('بند rms')}'), findsOneWidget);
    // Health: its week-2 item is open → "now".
    expect(find.text('${RoadmapStrings.stepNow}: ${planDigits('بند h2')}'), findsOneWidget);
    // Inactive areas: one line per start phase, names folded underneath.
    expect(find.text(RoadmapStrings.startsInPhase(2)), findsOneWidget);
    expect(find.text(RoadmapStrings.startsInPhase(3)), findsOneWidget);
    expect(find.text(RoadmapStrings.phaseStartsAt(2, 5)), findsNothing);
    await tester.tap(find.text(RoadmapStrings.startsInPhase(2)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(RoadmapStrings.phaseStartsAt(2, 5)), findsOneWidget);

    final here = find.text(RoadmapStrings.youAreHere);
    await tester.scrollUntilVisible(here, 200, scrollable: find.byType(Scrollable).first);
    expect(here, findsOneWidget);
    expect(find.textContaining(RoadmapStrings.weekOfStation(2, 4)), findsOneWidget);
  });

  testWidgets('journey before the start: calm preview, "first step", starts-here tag', (
    tester,
  ) async {
    _register(DateTime(2026, 12, 3));
    await _pump(tester, const RoadmapPage());

    expect(find.text(RoadmapStrings.previewTitle), findsOneWidget);
    expect(find.text(WeekStrings.startsOn(start)), findsOneWidget);
    expect(find.byType(DsProgressBar), findsNothing);
    expect(find.textContaining(RoadmapStrings.stepFirst), findsWidgets);
    final tag = find.text(RoadmapStrings.startsHere);
    await tester.scrollUntilVisible(tag, 200, scrollable: find.byType(Scrollable).first);
    expect(tag, findsOneWidget);
    expect(find.text(RoadmapStrings.youAreHere), findsNothing);
  });

  testWidgets('journey after week 12: month headline, all areas active', (tester) async {
    _register(DateTime(2027, 2, 28)); // week 13 → month 4
    await _pump(tester, const RoadmapPage());

    expect(find.text(WeekStrings.monthN(4)), findsWidgets); // header (+ timeline station)
    expect(find.text('${S.week(13)} · ${S.phase(3)}'), findsOneWidget);
    expect(find.text('${RoadmapStrings.stepNow}: ${planDigits('بند rm4')}'), findsOneWidget);
    expect(find.text(RoadmapStrings.startsInPhase(2)), findsNothing);
  });

  testWidgets('area detail: current week open, past folded with x من y, tabs, status', (
    tester,
  ) async {
    _register(DateTime(2026, 12, 14)); // week 2
    await _pump(tester, const RoadmapAreaPage(areaId: 'religion'));

    expect(find.text(RoadmapStrings.currentPeriod), findsOneWidget);
    expect(find.text(planDigits('بند r2')), findsOneWidget); // current week is open
    expect(find.text(planDigits('بند r1a')), findsNothing); // past week folded…
    expect(find.text(RoadmapStrings.doneOf(1, 2)), findsOneWidget); // …with its count
    expect(find.text(planDigits('بند r3')), findsNothing); // future folded

    // Open week 1 and cycle an item.
    await tester.tap(find.text(S.week(1)));
    await tester.pump(const Duration(milliseconds: 300));
    final todo = find.text(RoadmapStrings.statusTodo).first;
    await tester.ensureVisible(todo);
    await tester.pump();
    await tester.tap(todo);
    await tester.pump(const Duration(milliseconds: 300));
    verify(() => roadmap.setStatus('r1b', ItemStatus.doing)).called(1);

    await tester.tap(find.text(RoadmapStrings.tabMonths));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(RoadmapStrings.month(4)), findsOneWidget);

    await tester.tap(find.text(RoadmapStrings.tabMilestones));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(planDigits('بند rms')), findsOneWidget);
  });

  testWidgets('inactive area detail: banner, read-only items', (tester) async {
    _register(DateTime(2026, 12, 14));
    await _pump(tester, const RoadmapAreaPage(areaId: 'english'));

    expect(find.text(RoadmapStrings.inactiveBanner(2, 5)), findsOneWidget);
    await tester.tap(find.text(S.week(5)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(RoadmapStrings.statusTodo));
    await tester.pump();
    verifyNever(() => roadmap.setStatus(any(), any()));
  });
}
