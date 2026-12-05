import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/program/areas_repository.dart';
import '../../../../core/program/program_calendar.dart';
import '../../../../core/utils/dates.dart';
import '../../../profile/domain/profile_repository.dart';
import '../../../roadmap/domain/item_status.dart';
import '../../../roadmap/domain/roadmap_repository.dart';
import '../../../stats/domain/stats_repository.dart';
import '../../domain/reviews_repository.dart';
import '../../domain/week_log_stats.dart';
import '../../domain/week_plan.dart';
import '../../domain/weekly_checkin.dart';
import 'checkin_state.dart';

/// The 4-step Friday check-in. Step 1 is filled from the week's `days`;
/// the rest are a few short answers. Saves one `weekly_reviews` row with
/// `written_by = 'user'` (the same row Claude reads on Fridays).
class CheckinCubit extends Cubit<CheckinState> {
  CheckinCubit(
    this._profile,
    this._areas,
    this._roadmap,
    this._reviews,
    this._days, {
    DateTime Function()? today,
  }) : _today = today ?? Dates.today,
       super(const CheckinState());

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final ReviewsRepository _reviews;
  final StatsRepository _days;
  final DateTime Function() _today;

  /// Cache-first: the numbers paint at once, then the week's days are
  /// refreshed once (the check-in is a one-off, no need to keep syncing).
  Future<void> load() async {
    emit(_build());
    final weekStart = state.checkin!.weekStart;
    try {
      await Future.wait<Object?>([
        _days.refreshDays(weekStart, Dates.addDays(weekStart, 6)),
        _reviews.refresh(weekStart),
      ]);
    } catch (_) {
      // Cached numbers are good enough.
    }
    if (isClosed) return;
    final fresh = _build();
    // Keep anything already typed while the refresh ran.
    final typed = state.checkin!;
    emit(
      CheckinState(
        status: CheckinStatus.editing,
        step: state.step,
        week: fresh.week,
        checkin: fresh.checkin!.copyWith(
          wins: typed.wins,
          obstacles: typed.obstacles,
          obstacleTags: typed.obstacleTags,
          focus: typed.focus,
        ),
        focusOptions: fresh.focusOptions,
        claudeReview: fresh.claudeReview,
      ),
    );
  }

  void next() {
    if (!state.isLast) emit(state.copyWith(step: state.step + 1));
  }

  /// Returns false on the first step (the page then closes).
  bool back() {
    if (state.step == 0) return false;
    emit(state.copyWith(step: state.step - 1));
    return true;
  }

  void setWins(String text) => _update((c) => c.copyWith(wins: text));

  /// Appends a suggestion as its own line (tapping twice doesn't duplicate).
  void addWin(String line) => _update((c) {
    final lines = c.wins.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.contains(line)) return c;
    return c.copyWith(wins: [...lines, line].join('\n'));
  });

  void setObstacles(String text) => _update((c) => c.copyWith(obstacles: text));

  void toggleObstacleTag(String tag) => _update((c) {
    final tags = [...c.obstacleTags];
    tags.contains(tag) ? tags.remove(tag) : tags.add(tag);
    return c.copyWith(obstacleTags: tags);
  });

  /// Picks up to [CheckinState.maxFocus]; a 4th tap is ignored.
  void toggleFocus(String title) => _update((c) {
    final picks = [...c.focus];
    if (picks.contains(title)) {
      picks.remove(title);
    } else if (picks.length < CheckinState.maxFocus) {
      picks.add(title);
    }
    return c.copyWith(focus: picks);
  });

  /// Saves the check-in. If Claude already reviewed this week we keep its
  /// row: `weekly_reviews` has one row per week, and overwriting would lose
  /// a review that was written from these same numbers.
  Future<void> finish() async {
    final c = state.checkin;
    if (c == null || state.status == CheckinStatus.saving) return;
    if (state.claudeReview != null) {
      emit(state.copyWith(status: CheckinStatus.saved));
      return;
    }
    emit(state.copyWith(status: CheckinStatus.saving));
    try {
      await _reviews.saveUserReview(c.toReview(_profile.current().userId));
      if (!isClosed) emit(state.copyWith(status: CheckinStatus.saved));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: CheckinStatus.error));
    }
  }

  void _update(WeeklyCheckin Function(WeeklyCheckin) change) {
    final c = state.checkin;
    if (c == null) return;
    emit(state.copyWith(checkin: change(c), status: CheckinStatus.editing));
  }

  CheckinState _build() {
    final calendar = ProgramCalendar(_profile.current().programStart);
    final today = _today();
    final pos = WeekPosition.of(calendar, today);
    final items = _roadmap.cachedItems();
    final progress = _roadmap.cachedProgress();
    final areas = _areas.cached();

    final thisWeek = WeekPlan.itemsForWeek(items, pos.week);
    final active = WeekPlan.activeAreas(areas, pos.phase).map((a) => a.id).toSet();
    final mine = thisWeek.where((i) => active.contains(i.areaId));

    final nextWeek = pos.week + 1;
    final nextActive = WeekPlan.activeAreas(
      areas,
      ProgramCalendar.phaseForWeek(nextWeek),
    ).map((a) => a.id).toList();
    final nextItems =
        WeekPlan.itemsForWeek(items, nextWeek).where((i) => nextActive.contains(i.areaId)).toList()
          ..sort((a, b) => nextActive.indexOf(a.areaId).compareTo(nextActive.indexOf(b.areaId)));

    final review = _reviews.cached(pos.weekStart);
    return CheckinState(
      status: CheckinStatus.editing,
      week: pos.week,
      checkin: WeeklyCheckin(
        weekStart: pos.weekStart,
        stats: WeekLogStats.of(
          weekStart: pos.weekStart,
          today: today,
          logs: _days.cachedDays(pos.weekStart, Dates.addDays(pos.weekStart, 6)),
        ),
        itemsDone: mine.where((i) => progress[i.id] == ItemStatus.done).length,
        itemsTotal: mine.length,
      ),
      focusOptions: [for (final i in nextItems) FocusOption(title: i.title, areaId: i.areaId)],
      claudeReview: review != null && review.writtenBy != 'user' ? review : null,
    );
  }
}
