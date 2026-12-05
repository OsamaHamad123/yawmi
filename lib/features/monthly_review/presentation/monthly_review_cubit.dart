import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/expense.dart';
import '../../../core/program/area.dart';
import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/utils/dates.dart';
import '../../money/domain/money_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../../stats/domain/sleep_target.dart';
import '../../stats/domain/stats_repository.dart';
import '../../weekly_log/domain/weekly_log_models.dart';
import '../../weekly_log/domain/weekly_log_repository.dart';
import '../domain/month_numbers.dart';
import '../domain/monthly_review.dart';
import '../domain/monthly_review_repository.dart';
import '../domain/monthly_review_schedule.dart';
import 'monthly_review_state.dart';

/// I4: the monthly review form and its archive. Cache first (numbers and a
/// saved review paint at once), then one refresh of the month's days,
/// expenses, wins and reviews.
class MonthlyReviewCubit extends Cubit<MonthlyReviewState> {
  MonthlyReviewCubit(
    this._repo,
    this._areas,
    this._profile,
    this._days, {
    this._money,
    this._log,
    PersonalTargets Function()? targets,
    DateTime Function()? today,
  }) : _targets = targets ?? (() => const PersonalTargets()),
       _today = today ?? Dates.today,
       super(const MonthlyReviewState());

  final MonthlyReviewRepository _repo;
  final AreasRepository _areas;
  final ProfileRepository _profile;
  final StatsRepository _days;

  /// Optional: without them, spend / wins are left out (tests, or a build
  /// without those features).
  final MoneyRepository? _money;
  final WeeklyLogRepository? _log;
  final PersonalTargets Function() _targets;
  final DateTime Function() _today;

  /// Set by the first edit: a refresh that lands later must not replace it.
  bool _edited = false;

  DateTime get _programStart => _profile.current().programStart;

  /// Opens [month] (any day of it), or the schedule's default month.
  Future<void> load({DateTime? month}) async {
    final today = _today();
    final m = MonthlyReview.monthOf(
      month ?? MonthlyReviewSchedule.defaultMonth(today, programStart: _programStart),
    );
    _edited = false;
    emit(_build(m, keepDraft: false));
    final last = DateTime(m.year, m.month + 1, 0);
    try {
      await Future.wait<Object?>([
        _repo.refresh(),
        _days.refreshDays(m, last),
        ?_money?.refreshExpenses(m, last),
        ?_log?.refresh(),
      ]);
    } catch (_) {
      // Cached numbers are good enough.
    }
    if (isClosed || state.month != m) return;
    emit(_build(m, keepDraft: _edited));
  }

  Future<void> selectMonth(DateTime month) => load(month: month);

  /// Tapping the selected value again clears it (not rated).
  void setRating(String areaId, int value) => _update((d) {
    final r = {...d.ratings};
    if (r[areaId] == value) {
      r.remove(areaId);
    } else {
      r[areaId] = value;
    }
    return d.copyWith(ratings: r);
  });

  void setBest(String text) => _update((d) => d.copyWith(best: text));

  void setOneChange(String text) => _update((d) => d.copyWith(oneChange: text));

  Future<void> save() async {
    final draft = state.draft;
    if (draft == null || draft.isEmpty) return;
    emit(state.copyWith(status: MonthlyReviewStatus.saving));
    await _repo.save(draft);
    if (isClosed) return;
    emit(state.copyWith(status: MonthlyReviewStatus.saved, wasSaved: true, archive: _archive()));
  }

  void _update(MonthlyReview Function(MonthlyReview) change) {
    final d = state.draft;
    if (d == null) return;
    _edited = true;
    emit(state.copyWith(status: MonthlyReviewStatus.editing, draft: change(d)));
  }

  List<MonthlyReview> _archive() =>
      _repo.cached().where((r) => !r.isEmpty).toList()..sort((a, b) => b.month.compareTo(a.month));

  MonthlyReviewState _build(DateTime month, {required bool keepDraft}) {
    final today = _today();
    final profile = _profile.current();
    final last = DateTime(month.year, month.month + 1, 0);
    final saved = _repo.cached().where((r) => r.month == month).firstOrNull;
    final all = [..._areas.cached()]..sort((a, b) => a.sort.compareTo(b.sort));
    final active = _activeAreas(all, month, today);
    final targets = _targets();
    final expenses = _money?.cachedExpenses(month, last) ?? const <Expense>[];
    final wins = _log?.cachedWins() ?? const <WinEntry>[];

    final draft = keepDraft && state.draft != null
        ? state.draft!
        : (saved ?? MonthlyReview(userId: '', month: month));
    return MonthlyReviewState(
      status: MonthlyReviewStatus.editing,
      month: month,
      choices: {
        ...MonthlyReviewSchedule.choices(today, programStart: profile.programStart),
        // An archived month opened from the list stays selectable.
        month,
      }.toList()..sort(),
      numbers: MonthNumbers.of(
        month: month,
        today: today,
        days: _days.cachedDays(month, last),
        expenses: expenses,
        wins: wins,
        programStart: profile.programStart,
        rate: _money?.usdEgpRate ?? profile.usdEgpRate,
        sleepTarget: targets.sleep,
        gymDaysPerWeek: targets.gymDaysPerWeek,
      ),
      areas: active,
      allAreas: all,
      draft: draft,
      wasSaved: saved != null,
      archive: _archive(),
    );
  }

  /// Areas active at the month's last counted day (phases only grow, so an
  /// area that started mid-month is rated too).
  List<Area> _activeAreas(List<Area> all, DateTime month, DateTime today) {
    final last = DateTime(month.year, month.month + 1, 0);
    final at = today.isBefore(last) ? today : last;
    final phase = ProgramCalendar(_programStart).phase(at);
    return [
      for (final a in all)
        if (ProgramCalendar.isAreaActive(phase: phase, areaPhaseStart: a.phaseStart)) a,
    ];
  }
}
