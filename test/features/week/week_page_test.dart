import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_repository.dart';
import 'package:yawmi/features/week/domain/reviews_repository.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/tasks_repository.dart';
import 'package:yawmi/features/week/domain/weekly_review.dart';
import 'package:yawmi/features/week/presentation/week_cubit.dart';
import 'package:yawmi/features/week/presentation/week_page.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Areas extends Mock implements AreasRepository {}

class _Roadmap extends Mock implements RoadmapRepository {}

class _Tasks extends Mock implements TasksRepository {}

class _Reviews extends Mock implements ReviewsRepository {}

void main() {
  tearDown(sl.reset);

  testWidgets('renders header, review, items and tasks; chip cycles status', (tester) async {
    final start = DateTime(2026, 12, 6);
    final profile = _Profile();
    final areas = _Areas();
    final roadmap = _Roadmap();
    final tasks = _Tasks();
    final reviews = _Reviews();
    final p = Profile(userId: 'u', programStart: start);
    const area = Area(id: 'a', nameAr: 'الدين', sort: 1, phaseStart: 1, color: '#0F5C55');
    const items = [
      RoadmapItem(
        id: 'i1',
        areaId: 'a',
        kind: RoadmapKind.week,
        period: 1,
        title: 'بند تجريبي',
        how: 'هيك',
        doneCriteria: 'خلص',
      ),
    ];
    final review = WeeklyReview(userId: 'u', weekStart: start, summary: 'ملخص');
    final claudeTask = Task(
      id: 't1',
      userId: 'u',
      areaId: 'a',
      weekStart: start,
      title: 'مهمة',
      source: TaskSource.claude,
      createdAt: start,
    );
    when(profile.current).thenReturn(p);
    when(profile.refresh).thenAnswer((_) async => p);
    when(areas.cached).thenReturn([area]);
    when(areas.refresh).thenAnswer((_) async => [area]);
    when(roadmap.cachedItems).thenReturn(items);
    when(roadmap.refreshItems).thenAnswer((_) async => items);
    when(roadmap.cachedProgress).thenReturn({});
    when(roadmap.refreshProgress).thenAnswer((_) async => {});
    when(() => roadmap.progressChanges).thenAnswer((_) => const Stream.empty());
    when(() => roadmap.setStatus('i1', ItemStatus.doing)).thenAnswer((_) async {});
    when(() => tasks.cachedForWeek(start)).thenReturn([claudeTask]);
    when(() => tasks.refreshForWeek(start)).thenAnswer((_) async => [claudeTask]);
    when(() => reviews.cached(start)).thenReturn(review);
    when(() => reviews.refresh(start)).thenAnswer((_) async => review);
    sl.registerFactory<WeekCubit>(
      () => WeekCubit(profile, areas, roadmap, tasks, reviews, today: () => DateTime(2026, 12, 7)),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(textDirection: TextDirection.rtl, child: WeekPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(WeekStrings.header(1, 1)), findsOneWidget);
    expect(find.text(WeekStrings.doneOf(0, 2)), findsOneWidget);
    expect(find.text('ملخص'), findsOneWidget);
    expect(find.text('بند تجريبي'), findsOneWidget);
    expect(find.text(WeekStrings.fromClaude), findsOneWidget);

    await tester.tap(find.text('بند تجريبي'));
    await tester.pumpAndSettle();
    expect(find.text(RoadmapStrings.how), findsOneWidget);

    await tester.tap(find.text(RoadmapStrings.statusTodo));
    await tester.pumpAndSettle();
    expect(find.text(RoadmapStrings.statusDoing), findsOneWidget);
    verify(() => roadmap.setStatus('i1', ItemStatus.doing)).called(1);
  });
}
