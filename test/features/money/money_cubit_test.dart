import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/data/allocation_settings_store.dart';
import 'package:yawmi/features/money/data/budget_limits_store.dart';
import 'package:yawmi/features/money/domain/allocation.dart';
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

class _MockAllocation extends Mock implements AllocationSettingsStore {}

Expense _exp(DateTime d, double amount, Currency c, ExpenseCategory cat) =>
    Expense(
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
  late StreamController<void> changes;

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
    registerFallbackValue(AllocationSettings.defaults);
  });

  setUp(() {
    repo = _MockRepo();
    limits = _MockLimits();
    changes = StreamController<void>.broadcast();
    when(() => repo.changes).thenAnswer((_) => changes.stream);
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
    when(() => repo.saveExpense(any(), wasWork: any(named: 'wasWork')))
        .thenAnswer((_) async {});
    when(() => repo.setAllocation(any(), any())).thenAnswer((_) async {});
    when(limits.read).thenReturn(const {});
    when(() => limits.write(any())).thenAnswer((_) async {});
  });

  tearDown(() => changes.close());

  MoneyCubit build() => MoneyCubit(
    repo,
    limits: limits,
    today: () => today,
    refreshDebounce: const Duration(milliseconds: 20),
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
      unawaited(
        c.addIncome(
          amount: 200,
          currency: Currency.usd,
          source: IncomeSource.hourly,
          date: today,
          note: '  ',
        ),
      );
    },
    skip: 1,
    expect: () => [
      isA<MoneyState>()
          .having((s) => s.income.first.amount, 'newest first', 200)
          .having((s) => s.income.first.note, 'blank note dropped', isNull)
          .having((s) => s.month!.income.usd, 'month', 300),
    ],
  );

  blocTest<MoneyCubit, MoneyState>(
    'a cache change elsewhere (e.g. the (+) sheet) reloads once, debounced, no spinner',
    build: build,
    act: (c) async {
      await c.load();
      clearInteractions(repo);
      when(() => repo.cachedExpenses(any(), any()))
          .thenReturn([...expenses, food.copyWith(id: 'new')]);
      // A burst (e.g. a pull writing many rows) = one re-read.
      for (var i = 0; i < 5; i++) {
        changes.add(null);
      }
    },
    wait: const Duration(milliseconds: 60),
    skip: 1, // load: the cache and the refresh are equal, so one state
    expect: () => [
      isA<MoneyState>()
          .having((s) => s.status, 'status', MoneyStatus.ready)
          .having((s) => s.month!.spend.egp, 'new expense counted', 600),
    ],
    verify: (_) {
      verify(() => repo.cachedExpenses(any(), any())).called(1);
      verifyNever(() => repo.refreshExpenses(any(), any()));
    },
  );

  test('close cancels the subscription and a pending reload', () async {
    final cubit = build();
    await cubit.load();
    changes.add(null);
    await cubit.close();
    expect(changes.hasListener, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 40)); // no emit after close
  });

  blocTest<MoneyCubit, MoneyState>(
    'setWork (J6): the expense leaves personal spend and is saved with wasWork',
    build: build,
    act: (c) async {
      await c.load();
      await c.setWork(food, isWork: true);
    },
    verify: (c) {
      final m = c.state.month!;
      expect(m.spend.egp, 400);
      expect(m.workSpend.egp, 100);
      expect(
        c.state.expenses.firstWhere((e) => e.id == food.id).isWork,
        isTrue,
      );
      verify(
        () => repo.saveExpense(food.copyWith(isWork: true)),
      ).called(1);
    },
  );

  blocTest<MoneyCubit, MoneyState>(
    'setAllocation (J4): stores the split JSON and shows envelope totals',
    build: build,
    act: (c) async {
      await c.load();
      await c.setAllocation(
        salary,
        AllocationMath.split(100, AllocationSettings.defaults),
      );
    },
    verify: (c) {
      final json = verify(() => repo.setAllocation(salary, captureAny()))
          .captured
          .single;
      expect(json, {'savings': 15.0, 'debt': 10.0, 'work': 3.0, 'vault': 72.0});
      expect(
        c.state.month!.envelopes[Envelope.savings],
        const CurrencyAmounts(usd: 15),
      );
      expect(c.state.income.single.allocation, json);
    },
  );

  test(
    'allocation settings come from the store; invalid ones are ignored',
    () async {
      final store = _MockAllocation();
      const custom = AllocationSettings({Envelope.savings: 25});
      when(store.read).thenReturn(custom);
      when(() => store.write(any())).thenAnswer((_) async {});
      final cubit = MoneyCubit(repo, allocation: store, today: () => today);
      expect(cubit.allocationSettings, custom);
      await cubit.setAllocationSettings(
        const AllocationSettings({Envelope.savings: 120}),
      );
      verifyNever(() => store.write(any()));
      await cubit.setAllocationSettings(AllocationSettings.defaults);
      verify(() => store.write(AllocationSettings.defaults)).called(1);
      expect(cubit.state.allocation, AllocationSettings.defaults);
      await cubit.close();
    },
  );

  test('setRate updates the profile', () async {
    final profiles = _MockProfiles();
    final p = Profile(userId: 'u', programStart: DateTime(2026, 12, 6));
    when(profiles.current).thenReturn(p);
    when(() => profiles.update(any()))
        .thenAnswer((i) async => i.positionalArguments.first as Profile);
    final cubit = MoneyCubit(repo, profiles: profiles, today: () => today);
    await cubit.setRate(48.5);
    verify(() => profiles.update(p.copyWith(usdEgpRate: 48.5))).called(1);
    await cubit.close();
  });
}
