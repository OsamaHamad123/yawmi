import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/progress/presentation/progress_page.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/roadmap/presentation/roadmap_cubit.dart';

class MockProfile extends Mock implements ProfileRepository {}

class MockAreas extends Mock implements AreasRepository {}

class MockRoadmap extends Mock implements RoadmapRepository {}

void main() {
  testWidgets('top section: plan snapshot with active areas + one line for later ones', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 6);
    final profile = MockProfile();
    final areas = MockAreas();
    final roadmap = MockRoadmap();
    final p = Profile(userId: 'u', programStart: start);
    const list = [
      Area(id: 'religion', nameAr: 'الدين والروح', sort: 1, phaseStart: 1),
      Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2),
      Area(id: 'tech', nameAr: 'التقنية', sort: 7, phaseStart: 3),
    ];
    const items = [
      RoadmapItem(id: 'a', areaId: 'religion', kind: RoadmapKind.week, period: 1, title: 'a'),
      RoadmapItem(id: 'b', areaId: 'religion', kind: RoadmapKind.week, period: 1, title: 'b'),
    ];
    when(profile.current).thenReturn(p);
    when(profile.refresh).thenAnswer((_) async => p);
    when(areas.cached).thenReturn(list);
    when(areas.refresh).thenAnswer((_) async => list);
    when(roadmap.cachedItems).thenReturn(items);
    when(roadmap.refreshItems).thenAnswer((_) async => items);
    when(roadmap.cachedProgress).thenReturn({});
    when(roadmap.refreshProgress).thenAnswer((_) async => {});
    when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());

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
        home: ProgressPage(
          statsBuilder: (header) => ListView(children: [header, const Placeholder()]),
          roadmapCubit: () =>
              RoadmapCubit(profile, areas, roadmap, today: () => DateTime(2026, 12, 8)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('الدين والروح'), findsOneWidget);
    expect(find.textContaining(RoadmapStrings.thisWeekItems(2)), findsOneWidget);
    expect(find.text(WeekStrings.laterAreas(2)), findsOneWidget);
    expect(find.text(RoadmapStrings.fullPlan), findsOneWidget);
    expect(find.byType(Placeholder), findsOneWidget);
  });
}
