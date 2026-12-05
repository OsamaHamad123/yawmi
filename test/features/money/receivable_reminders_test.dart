import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/money/domain/receivable.dart';
import 'package:yawmi/features/money/domain/receivable_reminders.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';

Receivable _r(
  String id, {
  DateTime? expected,
  DateTime? followUp,
  ReceivableStatus status = ReceivableStatus.open,
}) => Receivable(
  id: id,
  userId: 'u',
  amount: 500,
  fromWhom: 'Z3',
  expectedOn: expected,
  lastFollowUpOn: followUp,
  status: status,
  createdAt: DateTime(2026, 12),
);

void main() {
  final now = DateTime(2026, 12, 10, 12); // after 10:00

  test('future expected day → a "due" reminder that day at 10:00', () {
    final plan = ReceivableReminderPlanner.plan([
      _r('a', expected: DateTime(2026, 12, 15)),
    ], now);
    expect(plan.single.at, DateTime(2026, 12, 15, 10));
    expect(plan.single.kind, ReceivableReminderKind.due);
  });

  test(
    'today before 10:00 still fires today; after 10:00 it becomes a follow-up',
    () {
      final r = _r('a', expected: DateTime(2026, 12, 10));
      expect(
        ReceivableReminderPlanner.plan([
          r,
        ], DateTime(2026, 12, 10, 8)).single.at,
        DateTime(2026, 12, 10, 10),
      );
      final late = ReceivableReminderPlanner.plan([r], now).single;
      expect(late.kind, ReceivableReminderKind.followUp);
      expect(late.at, DateTime(2026, 12, 17, 10));
    },
  );

  test('overdue: weekly from the last follow-up, rolled into the future', () {
    final plan = ReceivableReminderPlanner.plan([
      _r('a', expected: DateTime(2026, 11)), // +7 steps → Dec 13
      _r('b', expected: DateTime(2026, 11), followUp: DateTime(2026, 12, 9)),
    ], now);
    expect(plan[0].at, DateTime(2026, 12, 13, 10));
    expect(plan[1].at, DateTime(2026, 12, 16, 10));
    expect(
      plan.every((p) => p.kind == ReceivableReminderKind.followUp),
      isTrue,
    );
  });

  test('paid or undated receivables get no reminder; slots are stable ids', () {
    final plan = ReceivableReminderPlanner.plan([
      _r(
        'paid',
        expected: DateTime(2026, 12, 20),
        status: ReceivableStatus.paid,
      ),
      _r('nodate'),
      _r('z', expected: DateTime(2026, 12, 20)),
      _r('y', expected: DateTime(2026, 12, 12)),
    ], now);
    expect(plan.map((p) => p.receivable.id), ['y', 'z']);
    expect(plan.map((p) => NotificationIds.receivable(p.slot)), [7000, 7001]);
    expect(
      plan.every(
        (p) => NotificationIds.isReceivable(NotificationIds.receivable(p.slot)),
      ),
      isTrue,
    );
    expect(NotificationIds.isReceivable(NotificationIds.weeklyReview), isFalse);
  });

  test('isOverdue only for open receivables past their date', () {
    final today = DateTime(2026, 12, 10);
    expect(_r('a', expected: DateTime(2026, 12, 9)).isOverdue(today), isTrue);
    expect(_r('a', expected: DateTime(2026, 12, 10)).isOverdue(today), isFalse);
    expect(
      _r(
        'a',
        expected: DateTime(2026, 12),
        status: ReceivableStatus.paid,
      ).isOverdue(today),
      isFalse,
    );
  });
}
