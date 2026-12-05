import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/insights/presentation/insights_card.dart';
import 'package:yawmi/features/insights/presentation/insights_cubit.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';

class _Days extends Mock implements StatsRepository {}

void main() {
  final today = DateTime(2027, 1, 14);
  late _Days days;
  late StreamController<void> changes;
  var logs = <DayLog>[];

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    days = _Days();
    changes = StreamController<void>.broadcast();
    logs = [];
    when(() => days.changes).thenAnswer((_) => changes.stream);
    when(() => days.cachedDays(any(), any())).thenAnswer((_) => logs);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);
  });

  tearDown(() => changes.close());

  test('cubit: loads, then follows the days cache', () async {
    final c = InsightsCubit(days, today: () => today, refreshDebounce: Duration.zero);
    await c.load();
    expect(c.state.loading, isFalse);
    expect(c.state.insights, isEmpty);
    verify(() => days.refreshDays(Dates.addDays(today, -InsightsCubit.window), today)).called(1);

    logs = [
      for (var n = 1; n <= 3; n++)
        DayLog(userId: 'u', date: Dates.addDays(today, -n), quranPages: 2),
    ];
    changes.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.state.insights.map((i) => i.text), contains(InsightsStrings.quranStreak(3)));
    await c.close();
  });

  Future<void> pump(WidgetTester tester, InsightsCubit c) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: Scaffold(
          body: ListView(children: [InsightsCard(cubit: c)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('card: a calm line without enough data', (tester) async {
    final c = InsightsCubit(days, today: () => today);
    await pump(tester, c);
    expect(find.text(InsightsStrings.title), findsOneWidget);
    expect(find.text(InsightsStrings.notEnough), findsOneWidget);
    await tester.runAsync(c.close);
  });

  testWidgets('card: the sentences, RTL, 130% text, no overflow', (tester) async {
    logs = [
      for (var n = 0; n <= 5; n++)
        DayLog(userId: 'u', date: Dates.addDays(today, -n), quranPages: 2),
    ];
    final c = InsightsCubit(days, today: () => today);
    await pump(tester, c);
    expect(find.text(InsightsStrings.quranStreak(6)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(c.close);
  });
}
