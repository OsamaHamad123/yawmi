import 'dart:async';

import 'package:yawmi/features/money/domain/money_plan_repository.dart';
import 'package:yawmi/features/money/domain/receivable.dart';
import 'package:yawmi/features/money/domain/receivable_reminders.dart';
import 'package:yawmi/features/money/domain/recurring_expense.dart';

/// In-memory [MoneyPlanRepository]: writes land in the maps, no server.
class FakeMoneyPlanRepository implements MoneyPlanRepository {
  FakeMoneyPlanRepository({
    List<Receivable> receivables = const [],
    List<RecurringExpense> recurring = const [],
  }) : receivables = {for (final r in receivables) r.id: r},
       recurring = {for (final r in recurring) r.id: r};

  final Map<String, Receivable> receivables;
  final Map<String, RecurringExpense> recurring;
  int refreshes = 0;

  @override
  String get userId => 'u';

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  List<Receivable> cachedReceivables() => receivables.values.toList();

  @override
  List<RecurringExpense> cachedRecurring() => recurring.values.toList();

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<void> saveReceivable(Receivable receivable) async =>
      receivables[receivable.id] = receivable;

  @override
  Future<void> deleteReceivable(String id) async => receivables.remove(id);

  @override
  Future<void> saveRecurring(RecurringExpense r) async => recurring[r.id] = r;

  @override
  Future<void> deleteRecurring(String id) async => recurring.remove(id);
}

/// Records every [sync] call.
class FakeReceivableReminders implements ReceivableReminders {
  final calls = <List<Receivable>>[];

  @override
  Future<void> sync(List<Receivable> receivables) async =>
      calls.add(List.of(receivables));
}
