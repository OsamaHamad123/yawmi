import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/domain/money_calculator.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/presentation/money_cubit.dart';
import 'package:yawmi/features/money/presentation/money_state.dart';

class _MockRepo extends Mock implements MoneyRepository {}

Expense _exp(DateTime d, double amount, Currency c, ExpenseCategory cat) => Expense(
      id: '${d.day}-$amount-${cat.name}',
      userId: 'u',
      date: d,
      createdAt: d,
      amount: amount,
      currency: c,
      category: cat,
    );

void main() {
  final today = DateTime(2026, 12, 20);
  late _MockRepo repo;

  final expenses = [
    _exp(DateTime(2026, 12, 20), 100, Currency.egp, ExpenseCategory.food),
    _exp(DateTime(2026, 12, 2), 50, Currency.egp, ExpenseCategory.food),
    _exp(DateTime(2026, 11, 25), 10, Currency.usd, ExpenseCategory.subs), // last 30, not this month
    _exp(DateTime(2026, 11, 2), 999, Currency.egp, ExpenseCategory.food), // too old
  ];
  final salary = Income(
    id: 'i1',
    userId: 'u',
    date: DateTime(2026, 12, 2),
    createdAt: DateTime(2026, 12, 2),
    amount: 500,
    source: IncomeSource.retainer,
  );

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(salary);
  });

  setUp(() {
    repo = _MockRepo();
    when(() => repo.userId).thenReturn('u');
    when(() => repo.usdEgpRate).thenReturn(null);
    when(() => repo.cachedExpenses(any(), any())).thenReturn(expenses);
    when(() => repo.cachedIncome(any(), any())).thenReturn([salary]);
    when(() => repo.refreshExpenses(any(), any())).thenAnswer((_) async => expenses);
    when(() => repo.refreshIncome(any(), any())).thenAnswer((_) async => [salary]);
    when(() => repo.addIncome(any())).thenAnswer((_) async {});
    when(() => repo.deleteIncome(any())).thenAnswer((_) async {});
  });

  blocTest<MoneyCubit, MoneyState>(
    'totals by currency and category from cache',
    build: () => MoneyCubit(repo, today: () => today),
    act: (c) => c.load(),
    verify: (c) {
      final o = c.state.overview!;
      expect(o.last30, const CurrencyAmounts(egp: 150, usd: 10));
      expect(o.spendThisMonth, const CurrencyAmounts(egp: 150));
      expect(o.incomeThisMonth, const CurrencyAmounts(usd: 500));
      expect(o.byCategory.first.category, ExpenseCategory.food);
      expect(o.byCategory.first.amounts, const CurrencyAmounts(egp: 150));
      // No rate: the USD-only category can't be compared in length.
      expect(o.byCategory.last.weight, 0);
      expect(c.state.income, [salary]);
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'with a rate, category bars are compared in EGP',
    setUp: () => when(() => repo.usdEgpRate).thenReturn(50),
    build: () => MoneyCubit(repo, today: () => today),
    act: (c) => c.load(),
    verify: (c) {
      final o = c.state.overview!;
      expect(o.last30.inEgp(o.rate), 650);
      expect(o.byCategory.first.category, ExpenseCategory.subs); // 500 EGP
      expect(o.byCategory.last.weight, closeTo(150 / 500, 1e-9));
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'addIncome updates state before the repository write',
    // The repository write never completes: the new state must still appear.
    setUp: () => when(() => repo.addIncome(any())).thenAnswer((_) => Completer<void>().future),
    build: () => MoneyCubit(repo, today: () => today),
    act: (c) async {
      await c.load();
      unawaited(c.addIncome(
        amount: 200,
        currency: Currency.usd,
        source: IncomeSource.hourly,
        date: today,
        note: '  ',
      ));
    },
    // load() emits once: the refreshed data equals the cache, so bloc skips it.
    skip: 1,
    expect: () => [
      isA<MoneyState>()
          .having((s) => s.income.first.amount, 'newest first', 200)
          .having((s) => s.income.first.note, 'blank note dropped', isNull)
          .having((s) => s.overview!.incomeThisMonth.usd, 'month', 700),
    ],
    verify: (_) => verify(() => repo.addIncome(any())).called(1),
  );

  blocTest<MoneyCubit, MoneyState>(
    'deleteIncome removes it and restoreIncome brings it back',
    build: () => MoneyCubit(repo, today: () => today),
    act: (c) async {
      await c.load();
      await c.deleteIncome(salary);
      await c.restoreIncome(salary);
    },
    skip: 1,
    expect: () => [
      isA<MoneyState>().having((s) => s.income, 'deleted', isEmpty),
      isA<MoneyState>().having((s) => s.income, 'restored', [salary]),
    ],
    verify: (_) => verify(() => repo.deleteIncome('i1')).called(1),
  );
}
