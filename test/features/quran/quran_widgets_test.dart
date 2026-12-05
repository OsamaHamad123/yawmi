import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/design_system_strings.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/quran/domain/hifz_week.dart';
import 'package:yawmi/features/quran/domain/quran_position_tracker.dart';
import 'package:yawmi/features/quran/domain/quran_progress.dart';
import 'package:yawmi/features/quran/presentation/hifz_cubit.dart';
import 'package:yawmi/features/quran/presentation/khatma_cubit.dart';
import 'package:yawmi/features/quran/presentation/widgets/hifz_checkin_card.dart';
import 'package:yawmi/features/quran/presentation/widgets/khatma_panel.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';

import 'quran_test_fakes.dart';

class _MockDays extends Mock implements StatsRepository {}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view
    ..physicalSize = const Size(360, 720)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: Directionality(textDirection: TextDirection.rtl, child: c!),
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final today = DateTime(2026, 12, 20);
  late FakeQuranRepository repo;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    DsHaptics.enabled = false;
  });

  setUp(() => repo = FakeQuranRepository());
  tearDown(() => repo.dispose());

  testWidgets('khatma: set the page with the keypad, then see page, % and forecast', (
    tester,
  ) async {
    final days = _MockDays();
    when(() => days.changes).thenAnswer((_) => const Stream.empty());
    when(() => days.cachedDays(any(), any())).thenReturn(const []);
    final cubit = KhatmaCubit(
      repo,
      QuranPositionTracker(repo, clock: () => today),
      days,
      clock: () => today,
    );
    await _pump(tester, KhatmaCard(cubit: cubit));
    expect(find.text(QuranStrings.notSet), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('khatma-edit')));
    await tester.pumpAndSettle();
    for (final k in ['3', '0', '3']) {
      await tester.tap(find.text(arNum(k)).last);
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('khatma-save-page')));
    await tester.pumpAndSettle();

    expect(find.text(QuranStrings.pageOf(303)), findsOneWidget);
    expect(find.text(QuranStrings.percent(50)), findsOneWidget);
    expect(find.text(QuranStrings.noPace), findsOneWidget);
    expect(repo.progress!.currentPage, 303);
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });

  testWidgets('hifz card: pick a surah, add lines, see last weeks', (tester) async {
    repo
      ..progress = QuranProgress(userId: 'u1', khatmaStarted: today)
      ..serverHifz.add(
        HifzWeek(userId: 'u1', weekStart: DateTime(2026, 12, 6), surah: 67, newLines: 12),
      );
    final cubit = HifzCubit(repo, weekStart: DateTime(2026, 12, 13));
    await _pump(tester, HifzCheckinCard(weekStart: DateTime(2026, 12, 13), cubit: cubit));
    // Last week's surah is carried over; history shows it.
    expect(find.text(QuranStrings.surahName(67)), findsNWidgets(2));
    expect(find.text(QuranStrings.linesShort(12)), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hifz-surah')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('surah-68')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('surah-68')));
    await tester.pumpAndSettle();
    expect(repo.savedHifz.last.surah, 68);

    await tester.tap(find.bySemanticsLabel('${DsStrings.increase} ${QuranStrings.newLines}'));
    await tester.pump();
    expect(repo.savedHifz.last.newLines, 1);
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });
}
