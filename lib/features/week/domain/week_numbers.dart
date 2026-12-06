import '../../../core/models/day_log.dart';
import '../../../core/models/income.dart';
import '../../../core/utils/dates.dart';
import '../../money/domain/income_goal.dart';

/// The three numbers plan v3 reads every Friday: money received this
/// week, outreach sent, and days up by 9:00.
class WeekNumbers {
  const WeekNumbers({required this.receivedUsd, required this.outreach, required this.wokeByNine});

  factory WeekNumbers.of({
    required Iterable<Income> income,
    required double? usdEgpRate,
    required Iterable<DayLog> days,
  }) {
    var outreach = 0;
    var woke = 0;
    for (final d in days) {
      outreach += d.outreach;
      final t = Dates.parseTime(d.wakeAt);
      if (t != null && t.hour * 60 + t.minute <= wakeTargetMinutes) woke++;
    }
    return WeekNumbers(
      receivedUsd: IncomeGoal.earnedUsd(income, usdEgpRate).round(),
      outreach: outreach,
      wokeByNine: woke,
    );
  }

  /// Plan v3: wake is fixed at 09:00.
  static const wakeTargetMinutes = 9 * 60;

  final int receivedUsd;
  final int outreach;
  final int wokeByNine;
}
