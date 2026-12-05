import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../../stats/domain/sleep_target.dart';
import '../../stats/domain/stats_repository.dart';
import '../domain/year_heatmap.dart';

class YearHeatmapState extends Equatable {
  const YearHeatmapState({this.year, this.selected});

  final HeatmapYear? year;

  /// The tapped day (its summary shows under the grid).
  final DateTime? selected;

  HeatCell? get selectedCell {
    final y = year, s = selected;
    if (y == null || s == null) return null;
    final i = Dates.daysBetween(y.start, s);
    return i < 0 || i >= y.cells.length ? null : y.cells[i];
  }

  @override
  List<Object?> get props => [year, selected];
}

/// M3: the program year grid. Reads the cached `days` of the year (≤ 364
/// tiny rows), refreshes them once, then follows the cache.
class YearHeatmapCubit extends Cubit<YearHeatmapState> {
  YearHeatmapCubit(
    this._days,
    this._profile, {
    PersonalTargets Function()? targets,
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 300),
  }) : _targets = targets ?? (() => const PersonalTargets()),
       _today = today ?? Dates.today,
       _debounceTime = refreshDebounce,
       super(const YearHeatmapState());

  final StatsRepository _days;
  final ProfileRepository _profile;
  final PersonalTargets Function() _targets;
  final DateTime Function() _today;
  final Duration _debounceTime;
  StreamSubscription<void>? _sub;
  Timer? _debounce;

  DateTime get _start => HeatmapYear.yearStart(_profile.current().programStart, _today());

  Future<void> load() async {
    _emit();
    _sub ??= _days.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(_debounceTime, _emit);
    });
    final today = _today();
    if (!today.isBefore(_start)) {
      try {
        await _days.refreshDays(_start, today);
      } catch (_) {
        // The cache is what we have.
      }
    }
    _emit();
  }

  /// Tapping the selected day again hides its summary.
  void select(DateTime date) {
    final d = Dates.dateOnly(date);
    emit(YearHeatmapState(year: state.year, selected: state.selected == d ? null : d));
  }

  void _emit() {
    if (isClosed) return;
    final today = _today();
    final start = _start;
    final days = today.isBefore(start) ? const <Never>[] : _days.cachedDays(start, today);
    emit(
      YearHeatmapState(
        year: HeatmapYear.of(
          programStart: _profile.current().programStart,
          today: today,
          days: days,
          sleepTarget: _targets().sleep,
        ),
        selected: state.selected,
      ),
    );
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
