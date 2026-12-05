import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/domain/money_repository.dart';
import 'package:yawmi/features/money/domain/receivable.dart';
import 'package:yawmi/features/money/domain/recurring_expense.dart';
import 'package:yawmi/features/money/presentation/money_plan_cubit.dart';
import 'package:yawmi/features/money/presentation/money_plan_state.dart';

import 'money_test_fakes.dart';

class _MockMoney extends Mock implements MoneyRepository {}

void main() {
  final today = DateTime(2026, 12, 10);
  late _MockMoney money;
  late FakeMoneyPlanRepository repo;
  late FakeReceivableReminders reminders;

  final claude = RecurringExpense(
    id: 'claude',
    userId: 'u',
    name: 'Claude',
    amount: 20,
    currency: Currency.usd,
    category: ExpenseCategory.tools,
    dayOfMonth: 5,
    isWork: true,
    createdAt: DateTime(2026, 11),
  );
  final gym = RecurringExpense(
    id: 'gym',
    userId: 'u',
    name: 'الجيم',
    amount: 600,
    dayOfMonth: 25,
    createdAt: DateTime(2026, 11),
  );
  final z3 = Receivable(
    id: 'z3',
    userId: 'u',
    amount: 500,
    fromWhom: 'Z3',
    expectedOn: DateTime(2026, 12, 20),
    createdAt: DateTime(2026, 12),
  );
  final friend = Receivable(
    id: 'f',
    userId: 'u',
    amount: 50,
    fromWhom: 'صاحبي',
    createdAt: DateTime(2026, 12),
  );

  setUpAll(
    () => registerFallbackValue(
      Expense(
        id: 'x',
        userId: 'u',
        date: today,
        createdAt: today,
        amount: 1,
        category: ExpenseCategory.other,
      ),
    ),
  );

  setUp(() {
    money = _MockMoney();
    when(() => money.userId).thenReturn('u');
    when(() => money.saveExpense(any(), wasWork: any(named: 'wasWork')))
        .thenAnswer((_) async {});
    when(() => money.deleteExpense(any())).thenAnswer((_) async {});
    repo = FakeMoneyPlanRepository(
      receivables: [z3, friend],
      recurring: [gym, claude],
    );
    reminders = FakeReceivableReminders();
  });

  MoneyPlanCubit build() =>
      MoneyPlanCubit(repo, money, reminders: reminders, today: () => today);

  blocTest<MoneyPlanCubit, MoneyPlanState>(
    'load: open receivables (dated first), subscriptions by day, only due ones asked',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      expect(repo.refreshes, 1);
      expect(c.state.receivables.map((r) => r.id), ['z3', 'f']);
      expect(c.state.recurring.map((r) => r.id), ['claude', 'gym']);
      expect(c.state.due.map((r) => r.id), ['claude']); // gym is on the 25th
      // Reminders armed from the loaded list.
      expect(reminders.calls.last.map((r) => r.id), containsAll(['z3', 'f']));
    },
  );

  blocTest<MoneyPlanCubit, MoneyPlanState>(
    'confirmDue logs a work expense on the due day and stops asking; undo reverts',
    build: build,
    act: (c) async {
      await c.load();
      final done = await c.confirmDue(claude);
      expect(c.state.due, isEmpty);
      final logged =
          verify(() => money.saveExpense(captureAny())).captured.single
              as Expense;
      expect(logged.date, DateTime(2026, 12, 5));
      expect(logged.amount, 20);
      expect(logged.currency, Currency.usd);
      expect(logged.isWork, isTrue);
      expect(logged.note, 'Claude');
      expect(repo.recurring['claude']!.lastLoggedMonth, DateTime(2026, 12));

      await c.undoConfirm(done.expense, done.previous);
      verify(() => money.deleteExpense(logged.id)).called(1);
    },
    verify: (c) => expect(c.state.due.map((r) => r.id), ['claude']),
  );

  blocTest<MoneyPlanCubit, MoneyPlanState>(
    'skipDue never logs an expense',
    build: build,
    act: (c) async {
      await c.load();
      await c.skipDue(claude);
    },
    verify: (c) {
      expect(c.state.due, isEmpty);
      verifyNever(
        () => money.saveExpense(any(), wasWork: any(named: 'wasWork')),
      );
    },
  );

  blocTest<MoneyPlanCubit, MoneyPlanState>(
    'markPaid hides it, re-arms reminders without it; undo brings it back',
    build: build,
    act: (c) async {
      await c.load();
      final before = await c.markPaid(z3);
      expect(c.state.receivables.map((r) => r.id), ['f']);
      expect(repo.receivables['z3']!.status, ReceivableStatus.paid);
      expect(repo.receivables['z3']!.paidOn, today);
      expect(
        reminders.calls.last.firstWhere((r) => r.id == 'z3').isOpen,
        isFalse,
      );
      await c.saveReceivable(before);
    },
    verify: (c) => expect(c.state.receivables.map((r) => r.id), ['z3', 'f']),
  );

  blocTest<MoneyPlanCubit, MoneyPlanState>(
    'followedUpToday stamps the date; delete removes and re-arms',
    build: build,
    act: (c) async {
      await c.load();
      await c.followedUpToday(friend);
      expect(repo.receivables['f']!.lastFollowUpOn, today);
      await c.deleteReceivable(friend);
    },
    verify: (c) {
      expect(c.state.receivables.map((r) => r.id), ['z3']);
      expect(reminders.calls.last.map((r) => r.id), ['z3']);
    },
  );
}
