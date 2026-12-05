import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/program/area.dart';
import '../../../../core/program/areas_repository.dart';
import '../../../../core/program/program_calendar.dart';
import '../../../../core/utils/dates.dart';
import '../../../profile/domain/profile_repository.dart';
import '../../../roadmap/domain/item_status.dart';
import '../../../roadmap/domain/roadmap_repository.dart';
import '../../../stats/domain/stats_repository.dart';
import '../../../weekly_log/domain/area_counter_config.dart';
import '../../../weekly_log/domain/body_trend.dart';
import '../../../weekly_log/domain/checkin_extras.dart';
import '../../../weekly_log/domain/weekly_log_models.dart';
import '../../../weekly_log/domain/weekly_log_repository.dart';
import '../../domain/reviews_repository.dart';
import '../../domain/task.dart';
import '../../domain/tasks_repository.dart';
import '../../domain/week_focus_repository.dart';
import '../../domain/week_log_stats.dart';
import '../../domain/week_plan.dart';
import '../../domain/weekly_checkin.dart';
import 'checkin_state.dart';

/// The Friday check-in. Step 1 is filled from the week's `days`; the rest
/// are a few short answers. Saves one `weekly_reviews` row with
/// `written_by = 'user'` (the same row Claude reads on Fridays), plus the
/// optional extras in their own tables via [WeeklyLogRepository]: wins
/// (K5), area counters (K1) and the monthly body check-in (G3). The last
/// steps are the planning ritual (H6): the focus picks are saved as next
/// week's plan ([WeekFocusRepository]) and the open free tasks picked in
/// the carry-over step move to next week.
class CheckinCubit extends Cubit<CheckinState> {
  CheckinCubit(
    this._profile,
    this._areas,
    this._roadmap,
    this._reviews,
    this._days, {
    this._log,
    this._plan,
    this._tasks,
    DateTime Function()? today,
  }) : _today = today ?? Dates.today,
       super(const CheckinState());

  final ProfileRepository _profile;
  final AreasRepository _areas;
  final RoadmapRepository _roadmap;
  final ReviewsRepository _reviews;
  final StatsRepository _days;

  /// Null in tests that don't care about the extras: they are then neither
  /// prefilled nor saved, and their steps are not shown.
  final WeeklyLogRepository? _log;

  /// H6. Null in tests that don't care: no plan saved / no carry-over step.
  final WeekFocusRepository? _plan;
  final TasksRepository? _tasks;
  final DateTime Function() _today;

  /// Set by the first answer typed: a refresh that lands later must not
  /// replace it with what was saved before.
  bool _edited = false;

  /// Cache-first: the numbers paint at once, then the week's days are
  /// refreshed once (the check-in is a one-off, no need to keep syncing).
  Future<void> load() async {
    emit(_build());
    final weekStart = state.checkin!.weekStart;
    try {
      await Future.wait<Object?>([
        _days.refreshDays(weekStart, Dates.addDays(weekStart, 6)),
        _reviews.refresh(weekStart),
        ?_log?.refresh(),
        ?_plan?.refresh(Dates.addDays(weekStart, 7)),
        ?_tasks?.refreshForWeek(weekStart),
      ]);
    } catch (_) {
      // Cached numbers are good enough.
    }
    if (isClosed) return;
    final fresh = _build();
    // Keep anything already typed while the refresh ran.
    final typed = state.checkin!;
    final steps = fresh.stepKinds;
    emit(
      CheckinState(
        status: CheckinStatus.editing,
        // Same step (by kind) even if the refresh changed the step list.
        step: steps.contains(state.current) ? steps.indexOf(state.current) : state.step,
        week: fresh.week,
        checkin: fresh.checkin!.copyWith(
          wins: _edited ? typed.wins : null,
          obstacles: typed.obstacles,
          obstacleTags: typed.obstacleTags,
          // Next week's saved plan (if any) prefills the picks.
          focus: _edited ? typed.focus : null,
        ),
        focusOptions: fresh.focusOptions,
        claudeReview: fresh.claudeReview,
        counterAreas: fresh.counterAreas,
        bodyMonth: fresh.bodyMonth,
        extras: _edited ? state.extras : fresh.extras,
        carryOptions: fresh.carryOptions,
        carry: [
          for (final id in state.carry)
            if (fresh.carryOptions.any((t) => t.id == id)) id,
        ],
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

  /// K5: win number [index] (0-based, of [WeeklyCheckin.maxWins]).
  void setWin(int index, String text) => _update((c) {
    if (index < 0 || index >= c.wins.length) return c;
    return c.copyWith(wins: [...c.wins]..[index] = text);
  });

  /// Puts a suggestion in the first empty slot (tapping twice doesn't
  /// duplicate; ignored when all 3 are filled).
  void addWin(String line) => _update((c) {
    if (c.winLines.contains(line)) return c;
    final slot = c.wins.indexWhere((w) => w.trim().isEmpty);
    if (slot < 0) return c;
    return c.copyWith(wins: [...c.wins]..[slot] = line);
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

  /// H6: picks / unpicks an open task to carry over to next week.
  void toggleCarry(String taskId) {
    if (state.checkin == null) return;
    final carry = [...state.carry];
    carry.contains(taskId) ? carry.remove(taskId) : carry.add(taskId);
    _edited = true;
    emit(state.copyWith(carry: carry, status: CheckinStatus.editing));
  }

  /// K1: [text] as typed; invalid / empty = not answered.
  void setCounter(String areaId, String key, String text) {
    final counter = AreaCounters.find(areaId, key);
    if (counter == null) return;
    _updateExtras((e) => e.withCounter(areaId, key, AreaCounters.parse(counter, text)));
  }

  void setCounterNote(String areaId, String note) => _updateExtras((e) => e.withNote(areaId, note));

  /// G3. Out-of-range values (a typo like 825) count as not answered.
  void setWeight(String text) => _updateExtras((e) => e.withWeight(_measure(text, 20, 400)));

  void setWaist(String text) => _updateExtras((e) => e.withWaist(_measure(text, 30, 300)));

  /// Tapping the selected value again clears it.
  void toggleEnergy(int value) =>
      _updateExtras((e) => e.withEnergy(e.energy == value ? null : value));

  static double? _measure(String text, double min, double max) {
    final v = double.tryParse(normalizeDigits(text.trim()));
    if (v == null || v < min || v > max) return null;
    return double.parse(v.toStringAsFixed(1));
  }

  /// Saves the check-in. If Claude already reviewed this week we keep its
  /// row: `weekly_reviews` has one row per week, and overwriting would lose
  /// a review that was written from these same numbers. The extras have
  /// their own tables, so they are saved either way.
  Future<void> finish() async {
    final c = state.checkin;
    if (c == null || state.status == CheckinStatus.saving) return;
    emit(state.copyWith(status: CheckinStatus.saving));
    try {
      final userId = _profile.current().userId;
      if (state.claudeReview == null) await _reviews.saveUserReview(c.toReview(userId));
      await _saveExtras(c, userId);
      await _savePlan(c);
      if (!isClosed) emit(state.copyWith(status: CheckinStatus.saved));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: CheckinStatus.error));
    }
  }

  Future<void> _saveExtras(WeeklyCheckin c, String userId) async {
    final log = _log;
    if (log == null) return;
    final week = c.weekStart;
    final hadWins = log.cachedWins().any((w) => w.weekStart == week);
    if (c.winLines.isNotEmpty || hadWins) await log.replaceWins(week, c.winLines);

    final saved = {for (final e in log.cachedCounters()) e.cacheKey};
    for (final area in state.counterAreas) {
      final entry = state.extras.entryFor(
        userId: userId,
        weekStart: week,
        areaId: area.id,
        existed: saved.contains(AreaCounterEntry.keyOf(week, area.id)),
      );
      if (entry != null) await log.saveCounters(entry);
    }

    final month = state.bodyMonth;
    if (month == null) return;
    final x = state.extras;
    if (!x.hasBody && !log.cachedBody().any((b) => b.month == month)) return;
    await log.saveBody(
      BodyCheckin(
        userId: userId,
        month: month,
        weightKg: x.weightKg,
        waistCm: x.waistCm,
        energy: x.energy,
      ),
    );
  }

  /// H6: the focus picks become next week's plan (by item id) and the
  /// picked open tasks move to next Sunday. Saved even when Claude wrote
  /// this week's review: the plan has its own table.
  Future<void> _savePlan(WeeklyCheckin c) async {
    final next = Dates.addDays(c.weekStart, 7);
    final plan = _plan;
    if (plan != null) {
      final ids = [
        for (final title in c.focus)
          ?state.focusOptions.where((o) => o.title == title).firstOrNull?.id,
      ];
      // Nothing picked and nothing saved before: no empty row.
      if (ids.isNotEmpty || plan.cached(next) != null) await plan.save(next, ids);
    }
    final tasks = _tasks;
    if (tasks == null) return;
    for (final t in state.carryOptions) {
      if (state.carry.contains(t.id)) await tasks.moveToWeek(t, next);
    }
  }

  void _update(WeeklyCheckin Function(WeeklyCheckin) change) {
    final c = state.checkin;
    if (c == null) return;
    _edited = true;
    emit(state.copyWith(checkin: change(c), status: CheckinStatus.editing));
  }

  void _updateExtras(CheckinExtras Function(CheckinExtras) change) {
    if (state.checkin == null) return;
    _edited = true;
    emit(state.copyWith(extras: change(state.extras), status: CheckinStatus.editing));
  }

  CheckinState _build() {
    final calendar = ProgramCalendar(_profile.current().programStart);
    final today = _today();
    final pos = WeekPosition.of(calendar, today);
    final items = _roadmap.cachedItems();
    final progress = _roadmap.cachedProgress();
    final areas = _areas.cached();

    final thisWeek = WeekPlan.itemsForWeek(items, pos.week);
    final activeAreas = WeekPlan.activeAreas(areas, pos.phase);
    final active = activeAreas.map((a) => a.id).toSet();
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
    final extras = _extrasOf(pos.weekStart, activeAreas);
    final options = [
      for (final i in nextItems) FocusOption(id: i.id, title: i.title, areaId: i.areaId),
    ];
    final planned = _plan?.cached(Dates.addDays(pos.weekStart, 7))?.focusItemIds ?? const [];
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
        wins: extras.wins,
        focus: [for (final id in planned) ?options.where((o) => o.id == id).firstOrNull?.title],
      ),
      focusOptions: options,
      claudeReview: review != null && review.writtenBy != 'user' ? review : null,
      counterAreas: extras.counterAreas,
      bodyMonth: extras.bodyMonth,
      extras: extras.saved,
      carryOptions: [
        for (final t in _tasks?.cachedForWeek(pos.weekStart) ?? const <Task>[])
          if (!t.done) t,
      ],
    );
  }

  /// Which optional steps this week has, prefilled with what was saved
  /// before (re-opening the check-in edits it instead of starting over).
  ({List<String> wins, List<Area> counterAreas, DateTime? bodyMonth, CheckinExtras saved})
  _extrasOf(DateTime week, List<Area> activeAreas) {
    final log = _log;
    const blank = ['', '', ''];
    if (log == null) {
      return (wins: blank, counterAreas: const [], bodyMonth: null, saved: const CheckinExtras());
    }
    final savedWins = log.cachedWins().where((w) => w.weekStart == week).toList()
      ..sort((a, b) => a.sort.compareTo(b.sort));
    final bodyMonth = BodySchedule.isBodyWeek(week) ? BodySchedule.monthOf(week) : null;
    return (
      wins: [
        for (var i = 0; i < WeeklyCheckin.maxWins; i++)
          i < savedWins.length ? savedWins[i].text : '',
      ],
      counterAreas: activeAreas.where((a) => AreaCounters.of(a.id).isNotEmpty).toList(),
      bodyMonth: bodyMonth,
      saved: CheckinExtras.fromSaved(
        counters: log.cachedCounters().where((e) => e.weekStart == week),
        body: bodyMonth == null
            ? null
            : log.cachedBody().where((b) => b.month == bodyMonth).firstOrNull,
      ),
    );
  }
}
