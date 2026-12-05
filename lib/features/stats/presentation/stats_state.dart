import 'package:equatable/equatable.dart';

import '../domain/stats_calculator.dart';

enum StatsStatus { loading, ready }

class StatsState extends Equatable {
  const StatsState({
    this.status = StatsStatus.loading,
    this.period = 7,
    this.summary,
    this.streaks,
  });

  final StatsStatus status;

  /// 7 or 30 days.
  final int period;
  final StatsSummary? summary;
  final Streaks? streaks;

  @override
  List<Object?> get props => [status, period, summary, streaks];
}
