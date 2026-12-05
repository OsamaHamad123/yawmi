import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../stats/domain/stats_repository.dart';
import '../domain/khatma.dart';
import '../domain/quran_position_tracker.dart';
import '../domain/quran_repository.dart';
import 'khatma_state.dart';

/// The khatma card / sheet (F5): position, %, pace and forecast.
///
/// Reads the cache only (synchronous first paint) and follows it: Today's
/// stepper moves the position through [QuranPositionTracker], and the
/// pace comes from the cached `days`, so both stay live without polling.
class KhatmaCubit extends Cubit<KhatmaState> {
  KhatmaCubit(this._repo, this._tracker, this._days, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const KhatmaState());

  final QuranRepository _repo;
  final QuranPositionTracker _tracker;
  final StatsRepository _days;
  final DateTime Function() _clock;
  final _subs = <StreamSubscription<void>>[];

  Future<void> load() async {
    _emitFromCache();
    if (_subs.isEmpty) {
      _subs
        ..add(_repo.changes.listen((_) => _emitFromCache()))
        ..add(_days.changes.listen((_) => _emitFromCache()));
    }
    await _repo.refresh();
    _emitFromCache();
  }

  Future<void> setPage(int page) async {
    await _tracker.setPage(page);
    _emitFromCache();
  }

  void _emitFromCache() {
    if (isClosed) return;
    final today = Dates.dateOnly(_clock());
    final progress = _repo.cachedProgress();
    final from = Dates.addDays(today, -(Khatma.paceWindowDays - 1));
    final pace = Khatma.pace({
      for (final d in _days.cachedDays(from, today)) d.date: d.quranPages,
    }, today);
    emit(
      KhatmaState(
        loaded: true,
        progress: progress,
        pace: pace,
        finishBy: progress == null ? null : Khatma.forecast(progress, pace, today),
      ),
    );
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
