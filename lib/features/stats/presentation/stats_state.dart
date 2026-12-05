import 'package:equatable/equatable.dart';

import '../domain/habit_score.dart';
import '../domain/stats_calculator.dart';

enum StatsStatus { loading, ready }

/// Daily habits that get a "never miss twice" strength. Gym is weekly
/// (3 days, not 7), so it is shown as "x this week" instead.
enum StatsHabit { prayers, quran, focus, english }

class StatsState extends Equatable {
  const StatsState({
    this.status = StatsStatus.loading,
    this.period = 7,
    this.summary,
    this.habits = const {},
    this.gymThisWeek = 0,
  });

  final StatsStatus status;

  /// 7 or 30 days.
  final int period;
  final StatsSummary? summary;

  /// Only habits that were done at least once are listed.
  final Map<StatsHabit, HabitStrength> habits;

  /// Gym days since this calendar week's Sunday.
  final int gymThisWeek;

  @override
  List<Object?> get props => [status, period, summary, habits, gymThisWeek];
}
