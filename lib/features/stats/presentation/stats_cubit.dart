import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';
import '../domain/habit_score.dart';
import '../domain/stats_calculator.dart';
import '../domain/stats_repository.dart';
import 'stats_state.dart';

class StatsCubit extends Cubit<StatsState> {
  /// Listens to [StatsRepository.changes] (see MoneyCubit): a prayer logged
  /// on Today or a pull by another screen re-reads the cache, debounced by
  /// [refreshDebounce], so the Progress tab is never stale.
  StatsCubit(
    this._repo, {
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 200),
  }) : _today = today ?? Dates.today,
       super(const StatsState()) {
    _changes = _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(refreshDebounce, _reloadCache);
    });
  }

  final StatsRepository _repo;
  final DateTime Function() _today;
  late final StreamSubscription<void> _changes;
  Timer? _debounce;

  /// Habit strength needs more history than the 30-day view. ~4 months
  /// of tiny rows is cheap.
  static const historyDays = 120;

  List<DayLog> _days = const [];

  DateTime get _from {
    final t = _today();
    return DateTime(t.year, t.month, t.day - (historyDays - 1));
  }

  Future<void> load() async {
    _reloadCache();
    final fresh = await _repo.refreshDays(_from, _today());
    if (isClosed) return;
    _days = fresh;
    _emit(state.period);
  }

  void _reloadCache() {
    if (isClosed) return;
    _days = _repo.cachedDays(_from, _today());
    _emit(state.period);
  }

  /// Switching 7 ↔ 30 only recomputes; all data is already loaded.
  void setPeriod(int period) => _emit(period);

  static bool Function(DayLog) _rule(StatsHabit h) => switch (h) {
    StatsHabit.prayers => (d) => d.prayersDone == 5,
    StatsHabit.quran => (d) => d.quranPages > 0,
    StatsHabit.focus => (d) => d.focusSessions > 0,
    StatsHabit.english => (d) => d.englishMinutes > 0 || d.englishChecks.isNotEmpty,
  };

  void _emit(int period) {
    if (isClosed) return;
    final today = _today();
    final habits = <StatsHabit, HabitStrength>{};
    for (final h in StatsHabit.values) {
      final flags = HabitScore.flags(_days, today: today, done: _rule(h));
      if (!flags.contains(true)) continue; // never done: nothing to praise yet
      habits[h] = HabitScore.compute(flags);
    }
    emit(
      StatsState(
        status: StatsStatus.ready,
        period: period,
        summary: StatsCalculator.summarize(
          _days,
          today: today,
          period: period,
          since: _firstLogged(),
        ),
        habits: habits,
        gymThisWeek: StatsCalculator.streaks(_days, today: today).gymThisWeek,
      ),
    );
  }

  /// The first day anything was logged: earlier days count as "before
  /// you started", not as misses.
  DateTime? _firstLogged() {
    DateTime? first;
    for (final d in _days) {
      if (d.isUntouched) continue;
      if (first == null || d.date.isBefore(first)) first = d.date;
    }
    return first;
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _changes.cancel();
    return super.close();
  }
}
