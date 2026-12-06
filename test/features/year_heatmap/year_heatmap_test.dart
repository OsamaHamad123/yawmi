import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/stats/domain/sleep_target.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/year_heatmap/domain/year_heatmap.dart';
import 'package:yawmi/features/year_heatmap/presentation/year_heatmap_card.dart';
import 'package:yawmi/features/year_heatmap/presentation/year_heatmap_cubit.dart';
import 'package:yawmi/features/year_heatmap/presentation/year_heatmap_painter.dart';

class _Days extends Mock implements StatsRepository {}

class _Profile extends Mock implements ProfileRepository {}

final start = DateTime(2026, 12, 6);

DayLog full(DateTime d) => DayLog(
  userId: 'u',
  date: d,
  fajr: true,
  dhuhr: true,
  asr: true,
  maghrib: true,
  isha: true,
  quranPages: 2,
  sleepAt: '22:45',
);

void main() {
  group('DayCompleteness', () {
    const target = SleepTarget(23 * 60);

    test('5 prayers + Quran + bed on target = 7 units; gym does not count', () {
      expect(DayCompleteness.of(null, target), isNull);
      expect(DayCompleteness.of(DayLog(userId: 'u', date: start), target), isNull); // untouched
      expect(DayCompleteness.of(full(start), target), 1);
      expect(DayCompleteness.of(DayLog(userId: 'u', date: start, gym: true), target), 0);
      expect(
        DayCompleteness.of(DayLog(userId: 'u', date: start, fajr: true, dhuhr: true), target),
        2 / 7,
      );
    });

    test('levels 0..4', () {
      expect(DayCompleteness.level(0), 0);
      expect(DayCompleteness.level(1 / 7), 1);
      expect(DayCompleteness.level(3 / 7), 2);
      expect(DayCompleteness.level(5 / 7), 3);
      expect(DayCompleteness.level(6 / 7), 4);
      expect(DayCompleteness.level(1), 4);
    });
  });

  group('HeatmapYear', () {
    test('program year from the Sunday start; future cells; month labels', () {
      final y = HeatmapYear.of(
        programStart: start,
        today: DateTime(2026, 12, 8),
        days: [
          full(DateTime(2026, 12, 6)),
          DayLog(userId: 'u', date: DateTime(2026, 12, 7)),
        ],
      );
      expect(y.start, start);
      expect(y.cells, hasLength(52 * 7));
      expect(y.cellAt(0, 0)!.level, 4);
      expect(y.cellAt(0, 1)!.level, isNull); // untouched = empty
      expect(y.cellAt(0, 2)!.future, isFalse); // today
      expect(y.cellAt(0, 3)!.future, isTrue);
      expect(y.loggedDays, 1);
      expect(y.todayColumn, 0);
      // December at the start, January where the 1st falls (column 3).
      expect(y.monthLabels[0], 12);
      expect(y.monthLabels[3], 1);
      expect(y.monthLabels.length, 13); // ends Dec 4, 2027
    });

    test('before the program starts, the first year is shown, all in the future', () {
      final y = HeatmapYear.of(programStart: start, today: DateTime(2026, 12, 5), days: const []);
      expect(y.start, start);
      expect(y.cells.every((c) => c.future), isTrue);
    });

    test('the second program year starts after 52 weeks', () {
      final y = HeatmapYear.of(programStart: start, today: DateTime(2027, 12, 10), days: const []);
      expect(y.start, DateTime(2027, 12, 5));
    });
  });

  group('HeatmapGeometry', () {
    const ltr = HeatmapGeometry(
      cell: 16,
      gap: 4,
      labelHeight: 24,
      textDirection: TextDirection.ltr,
    );
    const rtl = HeatmapGeometry(
      cell: 16,
      gap: 4,
      labelHeight: 24,
      textDirection: TextDirection.rtl,
    );

    test('column 0 at the start side; hits map back', () {
      expect(ltr.columnX(0), 0);
      expect(rtl.columnX(0), rtl.size.width - 16);
      expect(ltr.hit(const Offset(5, 24 + 5)), (0, 0));
      expect(ltr.hit(const Offset(25, 24 + 45)), (1, 2));
      expect(rtl.hit(Offset(rtl.size.width - 5, 24 + 5)), (0, 0));
      expect(ltr.hit(const Offset(5, 10)), isNull); // label row
    });
  });

  testWidgets('card: RTL, little data, tap a day for its summary', (tester) async {
    final days = _Days();
    final profile = _Profile();
    final logs = [full(start)];
    when(() => days.changes).thenAnswer((_) => const Stream.empty());
    when(() => days.cachedDays(any(), any())).thenReturn(logs);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    final cubit = YearHeatmapCubit(days, profile, today: () => DateTime(2026, 12, 9));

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
          body: ListView(children: [YearHeatmapCard(cubit: cubit)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(InsightsStrings.heatmapTitle), findsOneWidget);
    expect(find.text(InsightsStrings.heatmapTapHint), findsOneWidget);
    expect(tester.takeException(), isNull);

    // RTL: week 1 is at the right edge of the grid; Sunday is the top row.
    final grid = find.byKey(const ValueKey('heatmap-grid'));
    final box = tester.getRect(grid);
    await tester.tapAt(Offset(box.right - 8, box.top + 24 + 8));
    await tester.pumpAndSettle();
    final summary = tester.widget<Text>(find.byKey(const ValueKey('heatmap-summary'))).data!;
    expect(summary, startsWith(InsightsStrings.heatmapDay('الأحد', 6, 'ديسمبر')));
    expect(summary, contains(InsightsStrings.heatmapPrayers(5)));

    // Tap again: hidden.
    await tester.tapAt(Offset(box.right - 8, box.top + 24 + 8));
    await tester.pumpAndSettle();
    expect(find.text(InsightsStrings.heatmapTapHint), findsOneWidget);
    await tester.runAsync(cubit.close);
  });

  testWidgets('a11y: week row with 48dp days, week labels, live summary', (tester) async {
    final days = _Days();
    final profile = _Profile();
    final logs = [full(start)];
    when(() => days.changes).thenAnswer((_) => const Stream.empty());
    when(() => days.cachedDays(any(), any())).thenReturn(logs);
    when(() => days.refreshDays(any(), any())).thenAnswer((_) async => logs);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    final cubit = YearHeatmapCubit(days, profile, today: () => DateTime(2026, 12, 16));
    final handle = tester.ensureSemantics();

    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [YearHeatmapCard(cubit: cubit)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Opens on today's week (week 2, from 13 Dec).
    String title() => tester.widget<Text>(find.byKey(const ValueKey('heatmap-week-title'))).data!;
    expect(title(), InsightsStrings.heatmapWeek(2, 13, 'ديسمبر'));
    await tester.tap(find.bySemanticsLabel(InsightsStrings.heatmapPrevWeek));
    await tester.pumpAndSettle();
    expect(title(), InsightsStrings.heatmapWeek(1, 6, 'ديسمبر'));

    // A day of the row: big enough, and its tap fills the live summary.
    final sunday = find.bySemanticsLabel(RegExp('^الأحد ٦ ديسمبر'));
    expect(tester.getSize(sunday).width, greaterThanOrEqualTo(48));
    await tester.tap(sunday);
    await tester.pumpAndSettle();
    final summary = find.byKey(const ValueKey('heatmap-summary'));
    expect(tester.widget<Text>(summary).data, contains(InsightsStrings.heatmapPrayers(5)));
    expect(
      tester.getSemantics(find.ancestor(of: summary, matching: find.byType(Semantics)).first),
      matchesSemantics(isLiveRegion: true, label: tester.widget<Text>(summary).data),
    );

    // Per-week labels from the painter, and a spoken legend.
    expect(
      find.semantics.byLabel(
        InsightsStrings.heatmapWeekSemantics(
          InsightsStrings.heatmapWeek(1, 6, 'ديسمبر'),
          1,
          future: false,
        ),
      ),
      findsOne,
    );
    expect(find.bySemanticsLabel(InsightsStrings.heatmapLegend), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await tester.runAsync(cubit.close);
  });
}
