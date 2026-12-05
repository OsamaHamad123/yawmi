import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../domain/milestone_detector.dart';
import '../domain/milestones_repository.dart';

class MilestonesState extends Equatable {
  const MilestonesState({this.reached = const [], this.card});

  /// Every milestone reached so far, newest first (the Stats list).
  final List<ReachedMilestone> reached;

  /// The one calm card to show on Today, or null.
  final ReachedMilestone? card;

  @override
  List<Object?> get props => [reached, card];
}

/// Gentle milestones (D2): recomputed from the cache whenever days or
/// expenses change; the Today card shows each milestone once.
class MilestonesCubit extends Cubit<MilestonesState> {
  MilestonesCubit(
    this._repo, {
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 300),
  }) : _today = today ?? Dates.today,
       super(const MilestonesState()) {
    _changes = _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(refreshDebounce, () => unawaited(load()));
    });
  }

  final MilestonesRepository _repo;
  final DateTime Function() _today;
  late final StreamSubscription<void> _changes;
  Timer? _debounce;

  /// A milestone older than this is listed in Stats but never pops up on
  /// Today (a "first Fajr week" card about last month would feel odd).
  static const freshFor = 7;

  Future<void> load() async {
    if (isClosed) return;
    final today = Dates.dateOnly(_today());
    final reached = MilestoneDetector.detect(
      days: _repo.cachedDays(),
      expenseDates: _repo.cachedExpenseDates(),
      today: today,
      gymTarget: _repo.gymTarget,
    );
    final seen = _repo.seen();
    final unseen = reached.where((m) => !seen.contains(m.id)).toList();
    final stale = [
      for (final m in unseen)
        if (Dates.daysBetween(m.reachedOn, today) >= freshFor) m.id,
    ];
    if (stale.isNotEmpty) await _repo.markSeen(stale);
    if (isClosed) return;
    final fresh = unseen.where((m) => !stale.contains(m.id)).toList();
    emit(
      MilestonesState(
        reached: reached.reversed.toList(),
        // Newest only: several at once would turn into a parade.
        card: fresh.isEmpty ? null : fresh.last,
      ),
    );
  }

  /// "تمام": the card (and any other pending one) won't show again.
  Future<void> dismiss() async {
    final seen = _repo.seen();
    final pending = [
      for (final m in state.reached)
        if (!seen.contains(m.id)) m.id,
    ];
    emit(MilestonesState(reached: state.reached));
    await _repo.markSeen(pending);
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _changes.cancel();
    return super.close();
  }
}
