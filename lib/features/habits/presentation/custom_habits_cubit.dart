import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/dates.dart';
import '../../stats/domain/habit_score.dart';
import '../domain/custom_habit.dart';
import '../domain/custom_habits_repository.dart';
import '../domain/habit_week.dart';

/// Result of adding / renaming a habit.
enum HabitEditResult { saved, invalidTitle, full }

class CustomHabitsState extends Equatable {
  const CustomHabitsState({
    required this.date,
    this.habits = const [],
    this.doneOnDate = const {},
    this.counts = const {},
    this.lastSeven = const {},
    this.strength = const {},
  });

  /// The day the tiles show (Today's date header).
  final DateTime date;

  /// Active (not archived) habits, in tile order.
  final List<CustomHabit> habits;

  /// Ids of [habits] done on [date] (a count habit: target reached).
  final Set<String> doneOnDate;

  /// Per count habit id: the amount logged on [date] (0 when none).
  final Map<String, int> counts;

  /// Per habit id: done / due days of the last 7 (ending today).
  final Map<String, HabitTally> lastSeven;

  /// Per habit id: "never miss twice" strength up to today.
  final Map<String, HabitStrength> strength;

  bool get canAdd => habits.length < CustomHabit.maxActive;

  /// The habits scheduled on [date]: Today shows only these.
  List<CustomHabit> get dueOnDate => [
    for (final h in habits)
      if (h.dueOn(date)) h,
  ];

  CustomHabitsState _with({Set<String>? doneOnDate, Map<String, int>? counts}) => CustomHabitsState(
    date: date,
    habits: habits,
    doneOnDate: doneOnDate ?? this.doneOnDate,
    counts: counts ?? this.counts,
    lastSeven: lastSeven,
    strength: strength,
  );

  @override
  List<Object?> get props => [date, habits, doneOnDate, counts, lastSeven, strength];
}

/// Custom habits (B12) for the Today tiles, the Settings section and the
/// Stats card. Optimistic like everything else: the cache is written first
/// and [CustomHabitsRepository.changes] re-reads it.
class CustomHabitsCubit extends Cubit<CustomHabitsState> {
  CustomHabitsCubit(
    this._repo, {
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 150),
  }) : _today = today ?? Dates.today,
       super(CustomHabitsState(date: Dates.dateOnly((today ?? Dates.today)()))) {
    _changes = _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(refreshDebounce, _reload);
    });
  }

  final CustomHabitsRepository _repo;
  final DateTime Function() _today;
  late final StreamSubscription<void> _changes;
  Timer? _debounce;
  static const _uuid = Uuid();

  /// Paints from cache at once, then pulls.
  Future<void> load() async {
    _reload();
    await _repo.refresh();
    _reload();
  }

  void showDate(DateTime date) {
    final d = Dates.dateOnly(date);
    if (d == state.date) return;
    _reload(date: d);
  }

  void _reload({DateTime? date}) {
    if (isClosed) return;
    final day = date ?? state.date;
    final today = _today();
    final habits = _repo.cachedHabits().where((h) => !h.archived).toList();
    final checks = _repo.cachedChecks();
    final dayKey = Dates.key(day);
    final onDay = {
      for (final c in checks)
        if (Dates.key(c.date) == dayKey) c.habitId: c,
    };
    emit(
      CustomHabitsState(
        date: day,
        habits: habits,
        doneOnDate: {
          for (final h in habits)
            if (h.isDone(onDay[h.id])) h.id,
        },
        counts: {
          for (final h in habits)
            if (h.target case final t?)
              h.id: switch (onDay[h.id]) {
                null => 0,
                final c => c.count ?? t,
              },
        },
        lastSeven: {for (final h in habits) h.id: HabitWeek.lastSeven(h, checks, today)},
        strength: {for (final h in habits) h.id: HabitWeek.strength(h, checks, today)},
      ),
    );
  }

  /// Flips a yes/no habit on the shown date. Returns the new value.
  Future<bool> toggle(String habitId) async {
    final done = !state.doneOnDate.contains(habitId);
    final next = {...state.doneOnDate};
    done ? next.add(habitId) : next.remove(habitId);
    emit(state._with(doneOnDate: next));
    await _repo.setDone(habitId, state.date, done: done);
    return done;
  }

  /// Moves a count habit's amount on the shown date by [delta] (never
  /// below 0). Returns the new amount.
  Future<int> addCount(String habitId, int delta) async {
    final target = _find(habitId)?.target;
    if (target == null) return 0;
    final value = ((state.counts[habitId] ?? 0) + delta).clamp(0, CustomHabit.maxTarget);
    final done = {...state.doneOnDate};
    value >= target ? done.add(habitId) : done.remove(habitId);
    emit(state._with(doneOnDate: done, counts: {...state.counts, habitId: value}));
    await _repo.setCount(habitId, state.date, value, target: target);
    return value;
  }

  Future<HabitEditResult> add(
    String rawTitle, {
    int weekdays = CustomHabit.everyDay,
    int? target,
  }) async {
    final title = CustomHabit.cleanTitle(rawTitle);
    if (title == null) return HabitEditResult.invalidTitle;
    if (!state.canAdd) return HabitEditResult.full;
    final sort = state.habits.fold<int>(-1, (m, h) => h.sort > m ? h.sort : m) + 1;
    await _repo.saveHabit(
      CustomHabit(
        id: _uuid.v4(),
        userId: _repo.userId,
        title: title,
        sort: sort,
        createdAt: DateTime.now().toUtc(),
        weekdays: _cleanWeekdays(weekdays),
        target: _cleanTarget(target),
      ),
    );
    _reload();
    return HabitEditResult.saved;
  }

  /// Renames [id]; with [weekdays] / [target] also changes its schedule
  /// ([clearTarget] turns a count habit back into yes/no).
  Future<HabitEditResult> rename(
    String id,
    String rawTitle, {
    int? weekdays,
    int? target,
    bool clearTarget = false,
  }) async {
    final title = CustomHabit.cleanTitle(rawTitle);
    if (title == null) return HabitEditResult.invalidTitle;
    final habit = _find(id);
    if (habit == null) return HabitEditResult.invalidTitle;
    final next = habit.copyWith(
      title: title,
      weekdays: weekdays == null ? habit.weekdays : _cleanWeekdays(weekdays),
      target: clearTarget ? null : (_cleanTarget(target) ?? habit.target),
    );
    if (next != habit) await _repo.saveHabit(next);
    _reload();
    return HabitEditResult.saved;
  }

  /// No day at all would hide the habit forever: treat it as every day.
  static int _cleanWeekdays(int w) {
    final m = w & CustomHabit.everyDay;
    return m == 0 ? CustomHabit.everyDay : m;
  }

  static int? _cleanTarget(int? t) => t == null || t < 1 ? null : t.clamp(1, CustomHabit.maxTarget);

  /// Hides [id] (history kept). Returns it, for an undo.
  Future<CustomHabit?> archive(String id) async {
    final habit = _find(id);
    if (habit == null) return null;
    await _repo.saveHabit(habit.copyWith(archived: true));
    _reload();
    return habit;
  }

  /// Undo of [archive]; refused when the others already fill the cap.
  Future<void> restore(CustomHabit habit) async {
    if (!state.canAdd) return;
    await _repo.saveHabit(habit.copyWith(archived: false));
    _reload();
  }

  CustomHabit? _find(String id) {
    for (final h in state.habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _changes.cancel();
    return super.close();
  }
}
