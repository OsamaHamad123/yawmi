import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/money/domain/due_subscriptions.dart';
import 'package:yawmi/features/money/domain/recurring_expense.dart';

RecurringExpense _sub(String name, int day, {DateTime? lastLogged}) =>
    RecurringExpense(
      id: name,
      userId: 'u',
      name: name,
      amount: 20,
      dayOfMonth: day,
      lastLoggedMonth: lastLogged,
      createdAt: DateTime(2026, 11),
    );

void main() {
  test('not due before its day, due on and after it', () {
    final s = _sub('Claude', 10);
    expect(DueSubscriptions.isDue(s, DateTime(2026, 12, 9)), isFalse);
    expect(DueSubscriptions.isDue(s, DateTime(2026, 12, 10)), isTrue);
    expect(DueSubscriptions.isDue(s, DateTime(2026, 12, 28, 23, 59)), isTrue);
  });

  test('logged (or skipped) this month = not due until next month', () {
    final s = _sub('Claude', 10, lastLogged: DateTime(2026, 12));
    expect(DueSubscriptions.isDue(s, DateTime(2026, 12, 20)), isFalse);
    expect(DueSubscriptions.isDue(s, DateTime(2027, 1, 9)), isFalse);
    expect(DueSubscriptions.isDue(s, DateTime(2027, 1, 10)), isTrue);
  });

  test('a 31st subscription is due on the last day of a short month', () {
    final s = _sub('Rent', 31);
    expect(
      DueSubscriptions.dueDate(s, DateTime(2027, 2, 5)),
      DateTime(2027, 2, 28),
    );
    expect(DueSubscriptions.isDue(s, DateTime(2027, 2, 27)), isFalse);
    expect(DueSubscriptions.isDue(s, DateTime(2027, 2, 28)), isTrue);
  });

  test('due list is sorted by day then name', () {
    final due = DueSubscriptions.due([
      _sub('b', 5),
      _sub('a', 5),
      _sub('c', 1),
      _sub('later', 25),
    ], DateTime(2026, 12, 10));
    expect(due.map((s) => s.name), ['c', 'a', 'b']);
  });
}
