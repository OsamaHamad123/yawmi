import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/item_status.dart';
import '../domain/roadmap_repository.dart';
import 'roadmap_state.dart';

/// Serves both the area list and the area detail page: the whole plan is
/// only ~345 small rows, so filtering in memory is simpler than two cubits.
class RoadmapCubit extends Cubit<RoadmapState> {
  RoadmapCubit(this._profile, this._areas, this._roadmap, {DateTime Function()? today})
    : _today = today ?? Dates.today,
      super(const RoadmapState()) {
    _progressSub = _roadmap.progressChanges.listen((_) {
      if (!isClosed) emit(state.copyWith(progress: _roadmap.cachedProgress()));
    });
  }

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final DateTime Function() _today;
  late final StreamSubscription<void> _progressSub;

  Future<void> load() async {
    emit(_fromCache());
    try {
      await Future.wait<Object?>([
        _profile.refresh(),
        _areas.refresh(),
        _roadmap.refreshItems(),
        _roadmap.refreshProgress(),
      ]);
    } catch (_) {
      // Keep showing the cache.
    }
    if (!isClosed) emit(_fromCache());
  }

  Future<void> cycleStatus(String itemId) => _setStatus(itemId, state.statusOf(itemId).next);

  /// Long-press: straight to done, or back to todo from done.
  Future<void> jumpStatus(String itemId) => _setStatus(itemId, state.statusOf(itemId).jump);

  Future<void> _setStatus(String itemId, ItemStatus next) async {
    emit(state.copyWith(progress: {...state.progress, itemId: next}));
    await _roadmap.setStatus(itemId, next);
  }

  RoadmapState _fromCache() {
    final calendar = ProgramCalendar(_profile.current().programStart);
    final today = _today();
    final week = calendar.week(today);
    return RoadmapState(
      loading: false,
      week: week,
      phase: ProgramCalendar.phaseForWeek(week),
      started: calendar.hasStarted(today),
      programStart: calendar.start,
      areas: _areas.cached(),
      items: _roadmap.cachedItems(),
      progress: _roadmap.cachedProgress(),
    );
  }

  @override
  Future<void> close() async {
    await _progressSub.cancel();
    return super.close();
  }
}
