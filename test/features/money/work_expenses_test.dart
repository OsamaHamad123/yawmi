import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/expense_writes.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/features/money/domain/money_calculator.dart';
import 'package:yawmi/features/money/domain/month_money.dart';

import '../../core/sync/fake_sync_remote.dart';

Expense _e(
  int day,
  double amount,
  ExpenseCategory c, {
  bool work = false,
  int i = 0,
}) => Expense(
  id: '$day-$i-${c.name}-$work',
  userId: 'u',
  date: DateTime(2026, 12, day),
  createdAt: DateTime(2026, 12, day, 12),
  amount: amount,
  category: c,
  isWork: work,
);

void main() {
  final today = DateTime(2026, 12, 10);

  group('MonthMoneyCalculator (J6 work, G4 eating out)', () {
    final expenses = [
      _e(1, 100, ExpenseCategory.food),
      _e(1, 50, ExpenseCategory.food, i: 1), // same day: still 1 day
      _e(3, 80, ExpenseCategory.food),
      _e(4, 1000, ExpenseCategory.tools, work: true),
      _e(
        5,
        200,
        ExpenseCategory.food,
        work: true,
      ), // client lunch: not eating out
      _e(6, 30, ExpenseCategory.coffee),
    ];

    test('work expenses are out of personal spend, categories and runway', () {
      final m = MonthMoneyCalculator.compute(
        expenses: expenses,
        income: const [],
        today: today,
        rate: null,
        limits: const {ExpenseCategory.food: 1000},
      );
      expect(m.spend, const CurrencyAmounts(egp: 260));
      expect(m.workSpend, const CurrencyAmounts(egp: 1200));
      expect(
        m.categories.map((c) => c.category),
        isNot(contains(ExpenseCategory.tools)),
      );
      expect(
        m.categories
            .firstWhere((c) => c.category == ExpenseCategory.food)
            .spentEgp,
        230,
      );
      expect(m.runway!.spent, 260);
    });

    test('eating out = days with a personal food expense this month', () {
      final m = MonthMoneyCalculator.compute(
        expenses: [
          ...expenses,
          _e(20, 10, ExpenseCategory.food),
        ], // future: ignored
        income: const [],
        today: today,
        rate: null,
      );
      expect(m.eatingOutDays, 2);
    });

    test('limit suggestions ignore work expenses', () {
      final s = MonthMoneyCalculator.suggestLimits(
        expenses: [
          Expense(
            id: 'w',
            userId: 'u',
            date: DateTime(2026, 11, 5),
            createdAt: DateTime(2026, 11, 5),
            amount: 5000,
            category: ExpenseCategory.tools,
            isWork: true,
          ),
        ],
        today: today,
        rate: null,
      );
      expect(s, isEmpty);
    });
  });

  group('server rows without the new columns', () {
    test(
      'Expense.fromServer keeps the local is_work until the server has it',
      () {
        final row = _e(1, 10, ExpenseCategory.tools).toServerRow();
        final cached = _e(1, 10, ExpenseCategory.tools, work: true).toJson();
        expect(row.containsKey('is_work'), isFalse);
        expect(Expense.fromServer(row, cached: cached).isWork, isTrue);
        // The server knows the column: it wins…
        expect(
          Expense.fromServer({...row, 'is_work': false}, cached: cached).isWork,
          isFalse,
        );
        // …unless the local write is still parked.
        expect(
          Expense.fromServer(
            {...row, 'is_work': false},
            cached: cached,
            keepLocalWork: true,
          ).isWork,
          isTrue,
        );
      },
    );

    test('Income.fromServer keeps a local split; toServerRow drops it', () {
      final i = Income(
        id: 'i',
        userId: 'u',
        date: DateTime(2026, 12, 2),
        createdAt: DateTime(2026, 12, 2),
        amount: 100,
        source: IncomeSource.friend,
        allocation: const {'savings': 15, 'vault': 85},
      );
      final row = i.toServerRow();
      expect(row.containsKey('allocation'), isFalse);
      expect(Income.fromServer(row, cached: i.toJson()).allocation, {
        'savings': 15.0,
        'vault': 85.0,
      });
      expect(
        Income.fromServer({
          ...row,
          'allocation': null,
        }, cached: i.toJson()).allocation,
        isNull,
      );
    });
  });

  group('enqueueExpenseUpsert', () {
    late Directory dir;
    late LocalStore store;
    late FakeRemote remote;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('yawmi_expense_writes');
      store = LocalStore();
      await store.initForTest(dir.path);
      remote = FakeRemote();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await Hive.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    Future<SyncQueue> run(Future<void> Function(SyncQueue q) body) async {
      final q = SyncQueue.withRemote(store, remote, random: Random(1));
      await body(q);
      await q.flush();
      await q.flush(force: true);
      q.dispose();
      return q;
    }

    test('personal expense: one op, never mentions is_work', () async {
      await run(
        (q) => enqueueExpenseUpsert(q, _e(1, 10, ExpenseCategory.food)),
      );
      expect(remote.sentRows.single.containsKey('is_work'), isFalse);
    });

    test(
      'work expense on an old server: main row lands, the flag is parked',
      () async {
        remote = _OldServer();
        final q = await run(
          (q) => enqueueExpenseUpsert(
            q,
            _e(1, 10, ExpenseCategory.tools, work: true),
          ),
        );
        expect(remote.sentRows.single.containsKey('is_work'), isFalse);
        expect(q.parkedCount, 1);
        expect(q.deadLetterCount, 0);
      },
    );

    test('edit back to personal sends the flag (false) too', () async {
      await run(
        (q) => enqueueExpenseUpsert(
          q,
          _e(1, 10, ExpenseCategory.tools),
          wasWork: true,
        ),
      );
      expect(remote.sentRows.length, 2);
      expect(remote.sentRows.last['is_work'], isFalse);
    });
  });
}

/// A server before migration 20261207000300: rejects `is_work`.
class _OldServer extends FakeRemote {
  @override
  Future<void> upsert(
    String table,
    Map<String, dynamic> row, {
    String? onConflict,
  }) {
    if (row.containsKey('is_work')) {
      throw const PostgrestException(
        message: 'unknown column',
        code: 'PGRST204',
      );
    }
    return super.upsert(table, row, onConflict: onConflict);
  }
}
