import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/week/domain/task.dart';

/// `timestamptz` columns must receive an instant (UTC + `Z`). A local time
/// without offset was stored 2–3 hours in the future by Postgres.
void main() {
  final local = DateTime(2026, 12, 10, 14, 30);

  test('Expense.created_at is UTC with Z, even from a local DateTime', () {
    final json = Expense(
      id: 'e',
      userId: 'u',
      date: DateTime(2026, 12, 10),
      createdAt: local,
      amount: 5,
      category: ExpenseCategory.food,
    ).toJson();
    expect(json['created_at'], local.toUtc().toIso8601String());
    expect((json['created_at'] as String).endsWith('Z'), isTrue);
    expect(json['date'], '2026-12-10', reason: 'date keys stay local');
    expect(Expense.fromJson(json).createdAt.isAtSameMomentAs(local), isTrue);
  });

  test('Income.created_at is UTC with Z', () {
    final json = Income(
      id: 'i',
      userId: 'u',
      date: DateTime(2026, 12, 10),
      createdAt: local,
      amount: 5,
      source: IncomeSource.other,
    ).toJson();
    expect((json['created_at'] as String).endsWith('Z'), isTrue);
  });

  test('Task created_at/done_at are UTC with Z; null done_at stays null', () {
    final task = Task(
      id: 't',
      userId: 'u',
      weekStart: DateTime(2026, 12, 6),
      title: 'x',
      createdAt: local,
    );
    expect((task.toJson()['created_at'] as String).endsWith('Z'), isTrue);
    expect(task.toJson()['done_at'], isNull);
    expect((task.copyWith(doneAt: local).toJson()['done_at'] as String).endsWith('Z'), isTrue);
  });

  test('legacy cached rows without offset still parse', () {
    final e = Expense.fromJson({
      'id': 'e',
      'user_id': 'u',
      'date': '2026-12-10',
      'created_at': '2026-12-10T14:30:00.000',
      'amount': 5,
      'category': 'food',
    });
    expect(e.createdAt, local);
  });
}
