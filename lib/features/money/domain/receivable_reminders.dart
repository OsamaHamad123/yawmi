import 'package:equatable/equatable.dart';

import '../../../core/utils/dates.dart';
import 'receivable.dart';

enum ReceivableReminderKind {
  /// On the expected day: "today X should pay".
  due,

  /// Overdue: a week after the expected day / the last follow-up.
  followUp,
}

/// One planned local notification for a receivable.
class PlannedReceivableReminder extends Equatable {
  const PlannedReceivableReminder({
    required this.slot,
    required this.at,
    required this.receivable,
    required this.kind,
  });

  /// 0..[ReceivableReminderPlanner.maxSlots)-1; the notification id is
  /// `NotificationIds.receivable(slot)`.
  final int slot;
  final DateTime at;
  final Receivable receivable;
  final ReceivableReminderKind kind;

  @override
  List<Object?> get props => [slot, at, receivable.id, kind];
}

/// Pure plan of the receivable reminders (J5): at most one upcoming
/// reminder per open receivable with an expected date.
///
/// * expected day still ahead (or today, before [hour]) → that day at [hour];
/// * overdue → the roadmap's rule "no reply in 7 days: follow up again":
///   7 days after the later of the expected day and the last follow-up,
///   rolled forward week by week until it is in the future.
abstract final class ReceivableReminderPlanner {
  static const hour = 10;
  static const followUpEvery = 7;
  static const maxSlots = 100;

  static List<PlannedReceivableReminder> plan(
    Iterable<Receivable> receivables,
    DateTime now,
  ) {
    final open =
        receivables.where((r) => r.isOpen && r.expectedOn != null).toList()
          // Stable slots: soonest first, then id.
          ..sort((a, b) {
            final byDate = a.expectedOn!.compareTo(b.expectedOn!);
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
    final out = <PlannedReceivableReminder>[];
    for (final r in open) {
      if (out.length >= maxSlots) break;
      final next = _next(r, now);
      if (next == null) continue;
      out.add(
        PlannedReceivableReminder(
          slot: out.length,
          at: next.at,
          receivable: r,
          kind: next.kind,
        ),
      );
    }
    return out;
  }

  static ({DateTime at, ReceivableReminderKind kind})? _next(
    Receivable r,
    DateTime now,
  ) {
    final expected = Dates.dateOnly(r.expectedOn!);
    final onExpected = _at(expected);
    if (onExpected.isAfter(now)) {
      return (at: onExpected, kind: ReceivableReminderKind.due);
    }
    final follow = r.lastFollowUpOn;
    var base = follow != null && follow.isAfter(expected)
        ? Dates.dateOnly(follow)
        : expected;
    var at = _at(Dates.addDays(base, followUpEvery));
    // Guard against absurd dates (bounded loop).
    for (var i = 0; i < 1000 && !at.isAfter(now); i++) {
      base = Dates.addDays(base, followUpEvery);
      at = _at(Dates.addDays(base, followUpEvery));
    }
    return at.isAfter(now)
        ? (at: at, kind: ReceivableReminderKind.followUp)
        : null;
  }

  static DateTime _at(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour);
}

/// Arms the plan as local notifications (the data layer owns the plugin).
abstract interface class ReceivableReminders {
  /// Cancels this feature's reminders and schedules the plan for
  /// [receivables]. Idempotent; never throws.
  Future<void> sync(List<Receivable> receivables);
}
