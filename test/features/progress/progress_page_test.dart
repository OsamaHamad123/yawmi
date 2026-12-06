import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/progress/presentation/progress_page.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/stats/presentation/stats_cubit.dart';

class _Repo extends Mock implements StatsRepository {}

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2026)));

  testWidgets('segments: summary → body → year; period toggle pinned; no plan, no gear', (
    tester,
  ) async {
    final repo = _Repo();
    final days = [
      for (var d = 6; d <= 9; d++)
        DayLog(userId: 'u', date: DateTime(2026, 12, d), fajr: true, quranPages: 2),
    ];
    when(() => repo.changes).thenAnswer((_) => const Stream.empty());
    when(() => repo.cachedDays(any(), any())).thenReturn(days);
    when(() => repo.refreshDays(any(), any())).thenAnswer((_) async => days);
    final cubit = StatsCubit(repo, today: () => DateTime(2026, 12, 9));

    tester.view
      ..physicalSize = const Size(360, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: ProgressPage(statsCubit: () => cubit),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(S.navProgress), findsOneWidget);
    expect(find.bySemanticsLabel(S.settings), findsNothing, reason: 'settings live on Today');
    expect(find.text(RoadmapStrings.fullPlan), findsNothing, reason: 'the plan lives in Week');
    expect(find.text(StatsStrings.prayers), findsOneWidget);
    expect(find.text(StatsStrings.strength), findsNothing);

    // The toggle stays on screen while the list scrolls.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StatsStrings.days30));
    await tester.pumpAndSettle();
    expect(cubit.state.period, 30);

    await tester.tap(find.byKey(const ValueKey('progress-segment-body')));
    await tester.pumpAndSettle();
    expect(find.text(StatsStrings.strength), findsOneWidget);
    expect(find.text(StatsStrings.prayers), findsNothing);

    await tester.tap(find.byKey(const ValueKey('progress-segment-year')));
    await tester.pumpAndSettle();
    expect(find.text(StatsStrings.days30), findsNothing, reason: 'no period for the year');
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });
}
