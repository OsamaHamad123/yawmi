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
import 'package:yawmi/features/money/domain/allocation.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/domain/receivable.dart';
import 'package:yawmi/features/money/domain/recurring_expense.dart';
import 'package:yawmi/features/money/presentation/money_cubit.dart';
import 'package:yawmi/features/money/presentation/money_page.dart';
import 'package:yawmi/features/money/presentation/money_plan_cubit.dart';
import 'package:yawmi/features/money/presentation/widgets/allocation_settings_sheet.dart';
import 'package:yawmi/features/money/presentation/widgets/expense_sheet.dart';
import 'package:yawmi/features/money/presentation/widgets/receivable_sheet.dart';
import 'package:yawmi/features/money/presentation/widgets/recurring_sheet.dart';

import 'money_test_fakes.dart';

class _MockRepo extends Mock implements MoneyRepository {}

/// Small phone + 130% text, RTL, light or dark. [open] gets a context
/// under the Navigator, to open a sheet from.
Future<void> _pumpHost(
  WidgetTester tester,
  Widget home, {
  bool dark = false,
}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

/// A button that opens [open] and stores what the sheet returned.
class _Opener<T> extends StatelessWidget {
  const _Opener(this.open, this.result);

  final Future<T?> Function(BuildContext) open;
  final List<T?> result;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Builder(
        builder: (c) => TextButton(
          onPressed: () async => result.add(await open(c)),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'receivable sheet validates, then returns the draft (dark: $dark)',
      (tester) async {
        final result = <ReceivableDraft?>[];
        await _pumpHost(
          tester,
          _Opener<ReceivableDraft>(
            (c) => showReceivableSheet(c, today: DateTime(2026, 12, 10)),
            result,
          ),
          dark: dark,
        );
        await _open(tester);
        expect(tester.takeException(), isNull);

        // No amount yet → a hint, nothing returned.
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('receivable-save')),
        );
        expect(find.text(MoneyStrings.invalidAmount), findsOneWidget);
        expect(result, isEmpty);

        await tester.enterText(
          find.byKey(const ValueKey('amount-field')),
          '٥٠٠',
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('receivable-save')),
        );
        expect(find.text(MoneyStrings.needWho), findsOneWidget);

        await tester.enterText(find.byKey(const ValueKey('who-field')), 'Z3');
        await _tapVisible(tester, find.text(MoneyStrings.followedUpToday));
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('receivable-save')),
        );
        final d = result.single!;
        expect(d.amount, 500);
        expect(d.currency, Currency.usd);
        expect(d.fromWhom, 'Z3');
        expect(d.lastFollowUpOn, DateTime(2026, 12, 10));
        expect(d.expectedOn, isNull);
      },
    );
  }

  testWidgets('recurring sheet: name, amount, day stepper, work toggle', (
    tester,
  ) async {
    final result = <RecurringDraft?>[];
    await _pumpHost(
      tester,
      _Opener<RecurringDraft>(showRecurringSheet, result),
    );
    await _open(tester);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const ValueKey('name-field')), 'Claude');
    await _tapVisible(tester, find.text(S.usd));
    await tester.enterText(find.byKey(const ValueKey('amount-field')), '20');
    await _tapVisible(tester, find.text(MoneyStrings.catTools));
    final plus = find.descendant(
      of: find.byKey(const ValueKey('day-stepper')),
      matching: find.byIcon(DsIconsBold.plus),
    );
    for (var i = 0; i < 4; i++) {
      await _tapVisible(tester, plus);
    }
    await _tapVisible(tester, find.text(MoneyStrings.workExpense));
    await _tapVisible(tester, find.byKey(const ValueKey('recurring-save')));
    final d = result.single!;
    expect(d.name, 'Claude');
    expect(d.amount, 20);
    expect(d.currency, Currency.usd);
    expect(d.category, ExpenseCategory.tools);
    expect(d.dayOfMonth, 5);
    expect(d.isWork, isTrue);
  });

  testWidgets(
    'allocation percents: over 100% disables save; rest goes to the vault',
    (tester) async {
      final result = <AllocationSettings?>[];
      await _pumpHost(
        tester,
        _Opener<AllocationSettings>(
          (c) => showAllocationSettingsSheet(
            c,
            current: const AllocationSettings({Envelope.savings: 98}),
          ),
          result,
        ),
        dark: true,
      );
      await _open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(MoneyStrings.percentRest(2)), findsOneWidget);

      final debtPlus = find.descendant(
        of: find.byKey(const ValueKey('pct-debt')),
        matching: find.byIcon(DsIconsBold.plus),
      );
      for (var i = 0; i < 3; i++) {
        await _tapVisible(tester, debtPlus);
      }
      expect(find.text(MoneyStrings.percentTooMuch), findsOneWidget);
      await _tapVisible(tester, find.text(MoneyStrings.save));
      expect(result, isEmpty); // disabled

      final debtMinus = find.descendant(
        of: find.byKey(const ValueKey('pct-debt')),
        matching: find.byIcon(DsIconsBold.minus),
      );
      await _tapVisible(tester, debtMinus);
      await _tapVisible(tester, find.text(MoneyStrings.save));
      expect(result.single!.percentOf(Envelope.debt), 2);
      expect(result.single!.percentOf(Envelope.vault), 0);
    },
  );

  testWidgets('expense sheet returns the new work flag, null when unchanged', (
    tester,
  ) async {
    final e = Expense(
      id: 'e',
      userId: 'u',
      date: DateTime(2026, 12, 3),
      createdAt: DateTime(2026, 12, 3),
      amount: 20,
      currency: Currency.usd,
      category: ExpenseCategory.tools,
      note: 'Claude',
    );
    final result = <bool?>[];
    await _pumpHost(
      tester,
      _Opener<bool>((c) => showExpenseSheet(c, e), result),
    );
    await _open(tester);
    await _tapVisible(tester, find.text(MoneyStrings.save));
    expect(result.single, isNull);

    await _open(tester);
    await _tapVisible(tester, find.text(MoneyStrings.workExpense));
    await _tapVisible(tester, find.text(MoneyStrings.save));
    expect(result.last, isTrue);
  });

  testWidgets(
    'Money page: due subscription confirm + receivable "وصلت", with undo',
    (tester) async {
      final today = DateTime(2026, 12, 10);
      final repo = _MockRepo();
      registerFallbackValue(
        Expense(
          id: 'x',
          userId: 'u',
          date: today,
          createdAt: today,
          amount: 1,
          category: ExpenseCategory.other,
        ),
      );
      final income = Income(
        id: 'i',
        userId: 'u',
        date: DateTime(2026, 12, 2),
        createdAt: DateTime(2026, 12, 2),
        amount: 500,
        source: IncomeSource.ownClient,
        allocation: const {'savings': 75, 'vault': 425},
      );
      when(() => repo.userId).thenReturn('u');
      when(() => repo.changes).thenAnswer((_) => const Stream.empty());
      when(() => repo.usdEgpRate).thenReturn(50);
      when(() => repo.cachedExpenses(any(), any())).thenReturn([]);
      when(() => repo.cachedIncome(any(), any())).thenReturn([income]);
      when(() => repo.refreshExpenses(any(), any()))
          .thenAnswer((_) async => []);
      when(() => repo.refreshIncome(any(), any()))
          .thenAnswer((_) async => [income]);
      when(() => repo.saveExpense(any(), wasWork: any(named: 'wasWork')))
          .thenAnswer((_) async {});
      when(() => repo.deleteExpense(any())).thenAnswer((_) async {});

      final plan = FakeMoneyPlanRepository(
        receivables: [
          Receivable(
            id: 'z3',
            userId: 'u',
            amount: 500,
            fromWhom: 'Z3',
            expectedOn: DateTime(2026, 12),
            createdAt: DateTime(2026, 11),
          ),
        ],
        recurring: [
          RecurringExpense(
            id: 'claude',
            userId: 'u',
            name: 'Claude',
            amount: 20,
            currency: Currency.usd,
            category: ExpenseCategory.tools,
            dayOfMonth: 5,
            isWork: true,
            createdAt: DateTime(2026, 11),
          ),
        ],
      );
      final c = MoneyCubit(repo, today: () => today);
      await c.load();
      final p = MoneyPlanCubit(plan, repo, today: () => today);
      await p.load();

      await _pumpHost(
        tester,
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: c),
            BlocProvider.value(value: p),
          ],
          child: const MoneyView(),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(MoneyStrings.dueTitle), findsOneWidget);

      await _tapVisible(tester, find.byKey(const ValueKey('confirm-claude')));
      final logged =
          verify(() => repo.saveExpense(captureAny())).captured.single
              as Expense;
      expect(logged.isWork, isTrue);
      expect(find.text(MoneyStrings.dueTitle), findsNothing);
      expect(find.text(MoneyStrings.subLogged('Claude')), findsOneWidget);
      await tester.tap(find.text(S.undo));
      await tester.pumpAndSettle();
      verify(() => repo.deleteExpense(logged.id)).called(1);
      expect(find.text(MoneyStrings.dueTitle), findsOneWidget);

      // Envelopes card shows this month's split.
      await tester.scrollUntilVisible(
        find.text(MoneyStrings.envSavings),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      final paid = find.byKey(const ValueKey('paid-z3'));
      await tester.scrollUntilVisible(
        paid,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(paid);
      await tester.pumpAndSettle();
      expect(plan.receivables['z3']!.status, ReceivableStatus.paid);
      expect(find.byKey(const ValueKey('paid-z3')), findsNothing);
      await tester.tap(find.text(S.undo));
      await tester.pumpAndSettle();
      expect(plan.receivables['z3']!.status, ReceivableStatus.open);

      await tester.runAsync(c.close);
      await tester.runAsync(p.close);
    },
  );
}
