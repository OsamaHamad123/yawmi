import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../domain/hifz_week.dart';
import '../domain/quran_repository.dart';

class HifzState extends Equatable {
  const HifzState({
    required this.weekStart,
    this.week,
    this.saved = false,
    this.history = const [],
  });

  final DateTime weekStart;

  /// This week's answers. Before he touches anything it is a draft that
  /// carries last week's surah over (most weeks continue the same surah).
  final HifzWeek? week;

  /// True once this week has a row (cache / server).
  final bool saved;

  /// Earlier weeks, newest first (at most [HifzCubit.historyLength]).
  final List<HifzWeek> history;

  @override
  List<Object?> get props => [weekStart, week, saved, history];
}

/// The optional hifz card of the Friday check-in (F6). Every change saves
/// at once (cache + sync queue); there is no "save" button.
class HifzCubit extends Cubit<HifzState> {
  HifzCubit(this._repo, {required DateTime weekStart})
    : super(HifzState(weekStart: Dates.dateOnly(weekStart)));

  final QuranRepository _repo;

  static const historyLength = 4;

  /// Cache first, then one pull (the check-in is a one-off screen).
  Future<void> load() async {
    _emitFromCache();
    await _repo.refresh();
    if (!isClosed) _emitFromCache();
  }

  void _emitFromCache() {
    final key = Dates.key(state.weekStart);
    final all = _repo.cachedHifzWeeks();
    final mine = all.where((w) => Dates.key(w.weekStart) == key).firstOrNull;
    final earlier = all.where((w) => w.weekStart.isBefore(state.weekStart)).toList();
    final lastSurah = earlier.firstOrNull?.surah;
    emit(
      HifzState(
        weekStart: state.weekStart,
        // Keep an unsaved draft the user is editing over a later pull.
        week:
            mine ??
            state.week ??
            (lastSurah == null
                ? null
                : HifzWeek(userId: _repo.userId, weekStart: state.weekStart, surah: lastSurah)),
        saved: mine != null || state.saved,
        history: earlier.take(historyLength).toList(),
      ),
    );
  }

  HifzWeek _base() =>
      state.week ?? HifzWeek(userId: _repo.userId, weekStart: state.weekStart, surah: 1);

  Future<void> _save(HifzWeek next) async {
    emit(HifzState(weekStart: state.weekStart, week: next, saved: true, history: state.history));
    await _repo.saveHifzWeek(next);
  }

  Future<void> setSurah(int surah) => _save(_base().copyWith(surah: surah.clamp(1, 114)));

  Future<void> setNewLines(int lines) =>
      _save(_base().copyWith(newLines: math.max(0, math.min(lines, HifzWeek.maxNewLines))));

  /// A review week has no new lines.
  Future<void> setReviewWeek({required bool review}) =>
      _save(_base().copyWith(reviewWeek: review, newLines: review ? 0 : _base().newLines));
}
