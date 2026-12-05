import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/design_system/design_system.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/money/data/budget_limits_store.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/presentation/money_cubit.dart';
import 'package:yawmi/features/money/presentation/money_page.dart';
import 'package:yawmi/features/money/presentation/money_plan_cubit.dart';

import 'money_test_fakes.dart';

class _MockRepo extends Mock implements MoneyRepository {}

class _MockLimits extends Mock implements BudgetLimitsStore {}

/// Small phone (360×640) + 130% text, RTL: the redesign's hardest case.
Future<void> pumpPage(WidgetTester tester, Widget page, {double textScale = 1.3}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls the page's list to the end, failing on any overflow on the way.
Future<void> scrollThrough(WidgetTester tester) async {
  final list = find.byType(Scrollable).first;
  for (var i = 0; i < 12; i++) {
    expect(tester.takeException(), isNull);
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
  }
  expect(tester.takeException(), isNull);
}

void main() {
  final today = DateTime(2026, 12, 10);
  late _MockRepo repo;
  late _MockLimits limits;

  Expense exp(int i, int day, double amount, ExpenseCategory c, {Currency cur = Currency.egp}) =>
      Expense(
        id: 'e$i',
        userId: 'u',
        date: DateTime(2026, 12, day),
        createdAt: DateTime(2026, 12, day, 12, i),
        amount: amount,
        currency: cur,
        category: c,
        note: i == 0 ? 'غدا مع الشباب' : null,
      );

  final expenses = [
    for (var i = 0; i < 7; i++) exp(i, 1 + i, 120.0 + i * 10, ExpenseCategory.values[i % 4]),
    exp(9, 9, 15, ExpenseCategory.subs, cur: Currency.usd),
  ];
  final income = [
    Income(
      id: 'i1',
      userId: 'u',
      date: DateTime(2026, 12, 2),
      createdAt: DateTime(2026, 12, 2),
      amount: 500,
      source: IncomeSource.ownClient,
      note: 'تطبيق',
    ),
  ];

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(income.first);
    registerFallbackValue(expenses.first);
  });

  setUp(() {
    repo = _MockRepo();
    limits = _MockLimits();
    when(() => repo.userId).thenReturn('u');
    when(() => repo.changes).thenAnswer((_) => const Stream.empty());
    when(() => repo.usdEgpRate).thenReturn(null);
    when(() => repo.cachedExpenses(any(), any())).thenReturn(expenses);
    when(() => repo.cachedIncome(any(), any())).thenReturn(income);
    when(() => repo.refreshExpenses(any(), any())).thenAnswer((_) async => expenses);
    when(() => repo.refreshIncome(any(), any())).thenAnswer((_) async => income);
    when(() => repo.addIncome(any())).thenAnswer((_) async {});
    when(() => repo.deleteExpense(any())).thenAnswer((_) async {});
    when(() => repo.restoreExpense(any())).thenAnswer((_) async {});
    when(() => repo.saveExpense(any(), wasWork: any(named: 'wasWork')))
        .thenAnswer((_) async {});
    when(() => repo.setAllocation(any(), any())).thenAnswer((_) async {});
    when(() => repo.deleteIncome(any())).thenAnswer((_) async {});
    when(limits.read).thenReturn({ExpenseCategory.food: 300});
  });

  Future<MoneyCubit> cubit() async {
    final c = MoneyCubit(repo, limits: limits, today: () => today);
    await c.load();
    return c;
  }

  Future<MoneyPlanCubit> planCubit() async {
    final p = MoneyPlanCubit(
      FakeMoneyPlanRepository(),
      repo,
      today: () => today,
    );
    await p.load();
    return p;
  }

  Widget view(MoneyCubit c, MoneyPlanCubit p) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: c),
      BlocProvider.value(value: p),
    ],
    child: const MoneyView(),
  );

  testWidgets(
    'small phone, 130% text, RTL: every section renders without overflow',
    (tester) async {
      final c = await cubit();
      final p = await planCubit();
      await pumpPage(tester, view(c, p));

      expect(find.text(MoneyStrings.spentThisMonth), findsOneWidget);
      // No rate + USD spend → the inline action, not instructions.
      expect(find.text(MoneyStrings.setRate), findsOneWidget);
      await scrollThrough(tester);
      expect(find.text(MoneyStrings.income), findsOneWidget);
      await tester.runAsync(c.close); // cancel() completes in the real zone
      await tester.runAsync(p.close);
    },
  );

  testWidgets('swiping an expense deletes it with undo', (tester) async {
    final c = await cubit();
    final p = await planCubit();
    await pumpPage(tester, view(c, p), textScale: 1);
    final row = find.byKey(const ValueKey('del-expense-e9'));
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    // Delete = drag toward the start (to the right in Arabic).
    await tester.drag(row, const Offset(500, 0));
    await tester.pumpAndSettle();
    verify(() => repo.deleteExpense('e9')).called(1);
    expect(find.text(MoneyStrings.expenseDeleted), findsOneWidget);
    await tester.tap(find.text(S.undo));
    await tester.pumpAndSettle();
    verify(() => repo.restoreExpense(any())).called(1);
    await tester.runAsync(c.close); // cancel() completes in the real zone
    await tester.runAsync(p.close);
  });

  testWidgets('add income: keypad amount, then picking a source saves it', (tester) async {
    final c = await cubit();
    final p = await planCubit();
    await pumpPage(tester, view(c, p), textScale: 1);
    final add = find.text(MoneyStrings.addIncome);
    await tester.scrollUntilVisible(add, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(add);
    await tester.pumpAndSettle();

    Finder key(String d) =>
        find.descendant(of: find.byType(DsNumericKeypad), matching: find.text(d));
    for (final d in ['٢', '٥', '٠']) {
      await tester.ensureVisible(key(d));
      await tester.pumpAndSettle();
      await tester.tap(key(d));
      await tester.pump();
    }
    await tester.ensureVisible(find.text(MoneyStrings.srcHourly));
    await tester.pumpAndSettle();
    await tester.tap(find.text(MoneyStrings.srcHourly));
    await tester.pumpAndSettle();

    final saved = verify(() => repo.addIncome(captureAny())).captured.single as Income;
    expect(saved.amount, 250);
    expect(saved.currency, Currency.usd);
    expect(saved.source, IncomeSource.hourly);
    expect(c.state.income.length, 2);

    // J4: the split sheet follows, with the default 15/10/3 %.
    expect(find.text(MoneyStrings.allocationSheetTitle), findsOneWidget);
    expect(find.text(MoneyStrings.envSavings), findsOneWidget);
    await tester.ensureVisible(find.text(MoneyStrings.allocationConfirm));
    await tester.pumpAndSettle();
    await tester.tap(find.text(MoneyStrings.allocationConfirm));
    await tester.pumpAndSettle();
    final split =
        verify(() => repo.setAllocation(any(), captureAny())).captured.single
            as Map<String, double>;
    expect(split, {'savings': 37.5, 'debt': 25.0, 'work': 7.5, 'vault': 180.0});
    expect(find.textContaining('مع التقسيم'), findsOneWidget);
    await tester.runAsync(c.close); // cancel() completes in the real zone
    await tester.runAsync(p.close);
  });
}
