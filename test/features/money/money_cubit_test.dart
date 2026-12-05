import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/data/budget_limits_store.dart';
import 'package:yawmi/features/money/domain/money_calculator.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/domain/month_money.dart';
import 'package:yawmi/features/money/presentation/money_cubit.dart';
import 'package:yawmi/features/money/presentation/money_state.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';

class _MockRepo extends Mock implements MoneyRepository {}

class _MockLimits extends Mock implements BudgetLimitsStore {}

class _MockProfiles extends Mock implements ProfileRepository {}

Expense _exp(DateTime d, double amount, Currency c, ExpenseCategory cat) => Expense(
      id: '${d.month}-${d.day}-$amount-${cat.name}',
      userId: 'u',
      date: d,
      createdAt: d,
      amount: amount,
      currency: c,
      category: cat,
    );

void main() {
  final today = DateTime(2026, 12, 10); // 21 days left in December
  late _MockRepo repo;
  late _MockLimits limits;

  final food = _exp(DateTime(2026, 12, 10), 100, Currency.egp, ExpenseCategory.food);
  final expenses = [
    food,
    _exp(DateTime(2026, 12, 2), 400, Currency.egp, ExpenseCategory.food),
    _exp(DateTime(2026, 12, 3), 10, Currency.usd, ExpenseCategory.subs),
    _exp(DateTime(2026, 11, 20), 1000, Currency.egp, ExpenseCategory.coffee), // last month
  ];
  final salary = Income(
    id: 'i1',
    userId: 'u',
    date: DateTime(2026, 12, 2),
    createdAt: DateTime(2026, 12, 2),
    amount: 100,
    source: IncomeSource.retainer,
  );

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(salary);
    registerFallbackValue(food);
    registerFallbackValue(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    registerFallbackValue(<ExpenseCategory, double>{});
  });

  setUp(() {
    repo = _MockRepo();
    limits = _MockLimits();
    when(() => repo.userId).thenReturn('u');
    when(() => repo.usdEgpRate).thenReturn(50);
    when(() => repo.cachedExpenses(any(), any())).thenReturn(expenses);
    when(() => repo.cachedIncome(any(), any())).thenReturn([salary]);
    when(() => repo.refreshExpenses(any(), any())).thenAnswer((_) async => expenses);
    when(() => repo.refreshIncome(any(), any())).thenAnswer((_) async => [salary]);
    when(() => repo.addIncome(any())).thenAnswer((_) async {});
    when(() => repo.deleteIncome(any())).thenAnswer((_) async {});
    when(() => repo.deleteExpense(any())).thenAnswer((_) async {});
    when(() => repo.restoreExpense(any())).thenAnswer((_) async {});
    when(limits.read).thenReturn(const {});
    when(() => limits.write(any())).thenAnswer((_) async {});
  });

  MoneyCubit build({StreamController<Object?>? changes}) => MoneyCubit(
        repo,
        limits: limits,
        localChanges: changes?.stream,
        today: () => today,
      );

  test('loads last month too, for the limit suggestions', () async {
    final cubit = build();
    await cubit.load();
    verify(() => repo.refreshExpenses(DateTime(2026, 11), today)).called(1);
    await cubit.close();
  });

  blocTest<MoneyCubit, MoneyState>(
    'month totals combine EGP + USD with the rate; last month is excluded',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      final m = c.state.month!;
      expect(m.spend, const CurrencyAmounts(egp: 500, usd: 10));
      expect(m.spendEgp, 1000); // 500 + 10 × 50
      expect(m.incomeEgp, 5000);
      expect(m.spendOfIncome, closeTo(0.2, 1e-9));
      expect(m.categories.first.category, ExpenseCategory.food);
      expect(c.state.expenses.map((e) => e.date.day), [10, 3, 2]); // newest first
      expect(c.state.suggestedLimits, {ExpenseCategory.coffee: 900});
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'runway from income: 1000 spent in 10 days, 4000 left → lasts the month',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      final r = c.state.month!.runway!;
      expect(r.base, RunwayBase.income);
      expect(r.dailyPace, 100);
      expect(r.daysLeft, 40);
      expect(r.daysToMonthEnd, 21);
      expect(r.lastsTheMonth, isTrue);
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'setLimits persists, flags categories and switches the runway to limits',
    build: build,
    act: (c) async {
      await c.load();
      await c.setLimits({ExpenseCategory.food: 600, ExpenseCategory.coffee: 0});
    },
    verify: (c) {
      verify(() => limits.write({ExpenseCategory.food: 600})).called(1);
      final m = c.state.month!;
      final foodRow = m.categories.firstWhere((x) => x.category == ExpenseCategory.food);
      expect(foodRow.ratio, closeTo(500 / 600, 1e-9));
      expect(foodRow.level, BudgetLevel.warn);
      expect(m.runway!.base, RunwayBase.limits);
      expect(m.runway!.exhausted, isTrue); // 1000 spent vs 600 planned
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'deleteExpense removes it now, restoreExpense brings it back (undo)',
    build: build,
    act: (c) async {
      await c.load();
      await c.deleteExpense(food);
      await c.restoreExpense(food);
    },
    skip: 1,
    expect: () => [
      isA<MoneyState>().having((s) => s.month!.spend.egp, 'deleted', 400),
      isA<MoneyState>().having((s) => s.month!.spend.egp, 'restored', 500),
    ],
    verify: (_) {
      verify(() => repo.deleteExpense(food.id)).called(1);
      verify(() => repo.restoreExpense(food)).called(1);
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'addIncome updates state before the repository write',
    // The repository write never completes: the new state must still appear.
    setUp: () => when(() => repo.addIncome(any())).thenAnswer((_) => Completer<void>().future),
    build: build,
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
    skip: 1,
    expect: () => [
      isA<MoneyState>()
          .having((s) => s.income.first.amount, 'newest first', 200)
          .having((s) => s.income.first.note, 'blank note dropped', isNull)
          .having((s) => s.month!.income.usd, 'month', 300),
    ],
  );

  test('a local write elsewhere (sync queue event) re-reads the cache', () async {
    final changes = StreamController<Object?>();
    final cubit = build(changes: changes);
    await cubit.load();
    when(() => repo.cachedExpenses(any(), any())).thenReturn([...expenses, food.copyWith(id: 'new')]);
    changes.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.month!.spend.egp, 600);
    await cubit.close();
    await changes.close();
  });

  test('setRate updates the profile', () async {
    final profiles = _MockProfiles();
    final p = Profile(userId: 'u', programStart: DateTime(2026, 12, 6));
    when(profiles.current).thenReturn(p);
    when(() => profiles.update(any())).thenAnswer((i) async => i.positionalArguments.first as Profile);
    final cubit = MoneyCubit(repo, profiles: profiles, today: () => today);
    await cubit.setRate(48.5);
    verify(() => profiles.update(p.copyWith(usdEgpRate: 48.5))).called(1);
    await cubit.close();
  });
}
