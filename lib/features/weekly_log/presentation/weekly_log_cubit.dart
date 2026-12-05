import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/program/area.dart';
import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/body_trend.dart';
import '../domain/weekly_log_models.dart';
import '../domain/weekly_log_repository.dart';

/// One week of the wins archive, newest first.
class WinsWeek extends Equatable {
  const WinsWeek({required this.weekStart, required this.week, required this.wins});

  final DateTime weekStart;

  /// Program week number.
  final int week;
  final List<WinEntry> wins;

  @override
  List<Object?> get props => [weekStart, week, wins];
}

/// One area's counter history, newest week first.
class AreaHistory extends Equatable {
  const AreaHistory({required this.area, required this.entries});

  final Area area;
  final List<AreaCounterEntry> entries;

  @override
  List<Object?> get props => [area, entries];
}

class WeeklyLogState extends Equatable {
  const WeeklyLogState({
    this.loading = true,
    this.wins = const [],
    this.counters = const [],
    this.body = const BodyTrend(),
    this.programStart,
  });

  final bool loading;
  final List<WinsWeek> wins;
  final List<AreaHistory> counters;
  final BodyTrend body;
  final DateTime? programStart;

  int get winCount => wins.fold(0, (n, w) => n + w.wins.length);

  @override
  List<Object?> get props => [loading, wins, counters, body, programStart];
}

/// Feeds the wins archive, the area counters history and the Stats body
/// card. Cache first, one refresh, then follows the cache (a check-in
/// saved elsewhere shows up without a pull).
class WeeklyLogCubit extends Cubit<WeeklyLogState> {
  WeeklyLogCubit(this._repo, this._areas, this._profile) : super(const WeeklyLogState());

  final WeeklyLogRepository _repo;
  final AreasRepository _areas;
  final ProfileRepository _profile;
  StreamSubscription<void>? _sub;
  Timer? _debounce;

  Future<void> load() async {
    _emitCached(loading: true);
    _sub ??= _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 50), () {
        if (!isClosed) _emitCached(loading: state.loading);
      });
    });
    try {
      await _repo.refresh();
    } catch (_) {
      // The cache is what we have.
    }
    if (!isClosed) _emitCached(loading: false);
  }

  void _emitCached({required bool loading}) {
    final calendar = ProgramCalendar(_profile.current().programStart);
    final byWeek = <DateTime, List<WinEntry>>{};
    for (final w in _repo.cachedWins()) {
      byWeek.putIfAbsent(w.weekStart, () => []).add(w);
    }
    final weeks = byWeek.keys.toList()..sort((a, b) => b.compareTo(a));

    final areas = _areas.cached();
    final byArea = <String, List<AreaCounterEntry>>{};
    for (final e in _repo.cachedCounters()) {
      if (!e.isEmpty) byArea.putIfAbsent(e.areaId, () => []).add(e);
    }

    emit(
      WeeklyLogState(
        loading: loading,
        programStart: calendar.start,
        wins: [
          for (final w in weeks)
            WinsWeek(
              weekStart: w,
              week: calendar.week(w),
              wins: byWeek[w]!..sort((a, b) => a.sort.compareTo(b.sort)),
            ),
        ],
        counters: [
          for (final a in areas)
            if (byArea[a.id] != null)
              AreaHistory(
                area: a,
                entries: byArea[a.id]!..sort((x, y) => y.weekStart.compareTo(x.weekStart)),
              ),
        ],
        body: BodyTrend.of(_repo.cachedBody()),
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
