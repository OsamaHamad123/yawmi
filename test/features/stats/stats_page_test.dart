import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/stats/presentation/stats_cubit.dart';
import 'package:yawmi/features/stats/presentation/stats_page.dart';

class _MockRepo extends Mock implements StatsRepository {}

Future<void> _pump(WidgetTester tester, Widget page) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(googleFonts: false),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final today = DateTime(2026, 12, 10);
  late _MockRepo repo;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = _MockRepo();
    when(() => repo.changes).thenAnswer((_) => const Stream.empty());
  });

  void serve(List<DayLog> days) {
    when(() => repo.cachedDays(any(), any())).thenReturn(days);
    when(() => repo.refreshDays(any(), any())).thenAnswer((_) async => days);
  }

  Future<StatsCubit> cubit() async {
    final c = StatsCubit(repo, today: () => today);
    await c.load();
    return c;
  }

  testWidgets('small phone, 130% text, RTL: all cards, no overflow, 7 ↔ 30', (tester) async {
    serve([
      for (var d = 1; d <= 10; d++)
        DayLog(
          userId: 'u',
          date: DateTime(2026, 12, d),
          fajr: d.isEven,
          dhuhr: true,
          asr: true,
          maghrib: true,
          isha: d != 5,
          quranPages: d % 3,
          gym: d % 2 == 0,
          sleepAt: d.isOdd ? '23:30:00' : '00:45:00',
          wakeAt: '06:${(d * 3).toString().padLeft(2, '0')}:00',
          focusSessions: d == 3 ? 2 : 0,
        ),
    ]);
    final c = await cubit();
    await _pump(tester, BlocProvider.value(value: c, child: const StatsView()));

    expect(find.text(StatsStrings.prayers), findsOneWidget);
    expect(find.text(StatsStrings.weakest(StatsStrings.fajr)), findsOneWidget);
    final list = find.byType(Scrollable).first;
    var sawEnglishEmpty = false;
    for (var i = 0; i < 8; i++) {
      expect(tester.takeException(), isNull);
      sawEnglishEmpty |= find.text(StatsStrings.englishEmpty).evaluate().isNotEmpty;
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text(StatsStrings.strength), findsOneWidget);
    // English was never logged: a friendly line, not a big zero.
    expect(sawEnglishEmpty, isTrue);
    expect(tester.takeException(), isNull);

    await tester.drag(list, const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StatsStrings.days30));
    await tester.pumpAndSettle();
    expect(c.state.period, 30);
    expect(tester.takeException(), isNull);
    await tester.runAsync(c.close); // cancel() completes in the real zone
  });

  testWidgets('nothing logged: one friendly line instead of a wall of zeros', (tester) async {
    serve(const []);
    final c = await cubit();
    await _pump(tester, BlocProvider.value(value: c, child: const StatsView()));
    expect(find.text(StatsStrings.noData), findsOneWidget);
    expect(find.text(StatsStrings.prayers), findsNothing);
    await tester.runAsync(c.close); // cancel() completes in the real zone
  });
}
