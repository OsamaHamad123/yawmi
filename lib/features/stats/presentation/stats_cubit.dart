import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';
import '../domain/stats_calculator.dart';
import '../domain/stats_repository.dart';
import 'stats_state.dart';

class StatsCubit extends Cubit<StatsState> {
  StatsCubit(this._repo, {DateTime Function()? today})
      : _today = today ?? Dates.today,
        super(const StatsState());

  final StatsRepository _repo;
  final DateTime Function() _today;

  /// Streaks can be longer than the 30-day view, so we load more history
  /// than we chart. ~4 months of tiny rows is cheap.
  static const historyDays = 120;

  List<DayLog> _days = const [];

  Future<void> load() async {
    final today = _today();
    final from = DateTime(today.year, today.month, today.day - (historyDays - 1));
    _days = _repo.cachedDays(from, today);
    _emit(state.period);
    final fresh = await _repo.refreshDays(from, today);
    if (isClosed) return;
    _days = fresh;
    _emit(state.period);
  }

  /// Switching 7 ↔ 30 only recomputes; all data is already loaded.
  void setPeriod(int period) => _emit(period);

  void _emit(int period) {
    if (isClosed) return;
    final today = _today();
    emit(StatsState(
      status: StatsStatus.ready,
      period: period,
      summary: StatsCalculator.summarize(_days, today: today, period: period),
      streaks: StatsCalculator.streaks(_days, today: today),
    ));
  }
}
