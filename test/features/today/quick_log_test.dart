import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/router/quick_log.dart';
import 'package:yawmi/features/today/presentation/today_quick_logs.dart';

import 'today_test_harness.dart';

/// The shell's (+) / deep links go through the registry with the shell's
/// context (no Today BlocProvider): these tests open handlers the same way.
void main() {
  late TodayFixture f;
  late QuickLogRegistry registry;

  setUpAll(TodayFixture.registerFallbacks);

  setUp(() {
    f = TodayFixture();
    registry = QuickLogRegistry();
    registerTodayQuickLogs(registry, () => f.cubit);
  });

  tearDown(() => f.cubit.close());

  Future<void> open(WidgetTester tester, QuickLogRequest request) async {
    await tester.tap(find.text('open-${request.kind.slug}'));
    await tester.pumpAndSettle();
  }

  Widget shell(List<QuickLogRequest> requests) => todayApp(
    Scaffold(
      body: Builder(
        builder: (context) => Column(
          children: [
            for (final r in requests)
              TextButton(
                onPressed: () => registry.open(context, r),
                child: Text('open-${r.kind.slug}'),
              ),
          ],
        ),
      ),
    ),
  );

  Finder key(String digit) =>
      find.descendant(of: find.byType(DsNumericKeypad), matching: find.text(digit));

  testWidgets('expense in 3 taps: ١ ٢ ٠ → أكل = saved, closed, undo', (tester) async {
    setPhone(tester, const Size(360, 800));
    const req = QuickLogRequest(QuickLogKind.expense);
    await tester.pumpWidget(shell([req]));
    await open(tester, req);

    // A category before any amount only asks for the amount.
    await tester.tap(find.byKey(const ValueKey('category-food')));
    await tester.pump();
    expect(find.text(TodayStrings.invalidAmount), findsOneWidget);
    verifyNever(() => f.expenses.add(any()));

    for (final d in ['١', '٢', '٠']) {
      await tester.tap(key(d));
      await tester.pump();
    }
    expect(find.textContaining('١٢٠'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('category-food')));
    await tester.pumpAndSettle();

    final added = verify(() => f.expenses.add(captureAny())).captured.single as Expense;
    expect(added.amount, 120);
    expect(added.currency, Currency.egp);
    expect(added.category, ExpenseCategory.food);
    expect(added.date, DateTime(2026, 12, 10));
    expect(find.byType(DsNumericKeypad), findsNothing, reason: 'sheet closed');
    expect(
      find.text(TodayStrings.expenseSaved('١٢٠ ج.م', TodayStrings.categoryFood)),
      findsOneWidget,
    );

    await tester.tap(find.text(S.undo));
    await tester.pumpAndSettle();
    verify(() => f.expenses.delete(added.id)).called(1);
  });

  testWidgets('USD toggle, decimals and a note', (tester) async {
    setPhone(tester, const Size(360, 900));
    const req = QuickLogRequest(QuickLogKind.expense);
    await tester.pumpWidget(shell([req]));
    await open(tester, req);

    await tester.tap(find.byKey(const ValueKey('currency-usd')));
    for (final d in ['١', '٢', '٫', '٥']) {
      await tester.tap(key(d));
      await tester.pump();
    }
    await tester.tap(find.text(TodayStrings.addNote));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'نتفليكس');
    await tester.tap(find.byKey(const ValueKey('category-subs')));
    await tester.pumpAndSettle();

    final added = verify(() => f.expenses.add(captureAny())).captured.single as Expense;
    expect(added.amount, 12.5);
    expect(added.currency, Currency.usd);
    expect(added.note, 'نتفليكس');
  });

  testWidgets('prayer quick log marks the due prayer, quran adds a page', (tester) async {
    setPhone(tester, const Size(360, 800));
    const prayer = QuickLogRequest(QuickLogKind.prayer);
    const quran = QuickLogRequest(QuickLogKind.quran);
    const sleep = QuickLogRequest(QuickLogKind.sleep);
    await tester.pumpWidget(shell([prayer, quran, sleep]));

    await open(tester, prayer); // 14:00 → Dhuhr
    expect(f.cache.values.single.dhuhr, isTrue);
    expect(find.text(TodayStrings.loggedPrayer(TodayStrings.dhuhr)), findsOneWidget);

    await open(tester, quran);
    expect(f.cubit.state.day.quranPages, 1);
    expect(find.text(TodayStrings.quranNow(1)), findsOneWidget);
    await tester.tap(find.text(S.undo));
    await tester.pumpAndSettle();
    expect(f.cubit.state.day.quranPages, 0);

    await open(tester, sleep);
    expect(f.cubit.state.day.sleepAt, '14:00:00');
  });

  testWidgets('a named prayer request already logged says so, writes nothing', (tester) async {
    setPhone(tester, const Size(360, 800));
    f.put(DayLog.empty('u', DateTime(2026, 12, 10)).copyWith(fajr: true));
    const req = QuickLogRequest(QuickLogKind.prayer, prayer: Prayer.fajr);
    await tester.pumpWidget(shell([req]));
    await open(tester, req);
    expect(find.text(TodayStrings.alreadyLogged(TodayStrings.fajr)), findsOneWidget);
    verifyNever(() => f.days.saveDay(any()));
  });

  test('income and task stay with their own features', () {
    expect(registry.hasHandler(QuickLogKind.income), isFalse);
    expect(registry.hasHandler(QuickLogKind.task), isFalse);
    for (final k in [
      QuickLogKind.expense,
      QuickLogKind.prayer,
      QuickLogKind.quran,
      QuickLogKind.gym,
      QuickLogKind.focus,
      QuickLogKind.english,
      QuickLogKind.sleep,
    ]) {
      expect(registry.hasHandler(k), isTrue, reason: k.name);
    }
  });
}
