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
    this.lastSeven = const {},
    this.strength = const {},
  });

  /// The day the tiles show (Today's date header).
  final DateTime date;

  /// Active (not archived) habits, in tile order.
  final List<CustomHabit> habits;

  /// Ids of [habits] done on [date].
  final Set<String> doneOnDate;

  /// Per habit id: done days of the last 7 (ending today).
  final Map<String, int> lastSeven;

  /// Per habit id: "never miss twice" strength up to today.
  final Map<String, HabitStrength> strength;

  bool get canAdd => habits.length < CustomHabit.maxActive;

  @override
  List<Object?> get props => [date, habits, doneOnDate, lastSeven, strength];
}

/// Custom yes/no habits (B12) for the Today tiles, the Settings section
/// and the Stats card. Optimistic like everything else: the cache is
/// written first and [CustomHabitsRepository.changes] re-reads it.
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
    emit(
      CustomHabitsState(
        date: day,
        habits: habits,
        doneOnDate: {
          for (final c in checks)
            if (Dates.key(c.date) == dayKey) c.habitId,
        }..retainWhere((id) => habits.any((h) => h.id == id)),
        lastSeven: {for (final h in habits) h.id: HabitWeek.lastSevenDays(checks, h.id, today)},
        strength: {for (final h in habits) h.id: HabitWeek.strength(h, checks, today)},
      ),
    );
  }

  /// Flips [habitId] on the shown date. Returns the new value.
  Future<bool> toggle(String habitId) async {
    final done = !state.doneOnDate.contains(habitId);
    final next = {...state.doneOnDate};
    done ? next.add(habitId) : next.remove(habitId);
    emit(
      CustomHabitsState(
        date: state.date,
        habits: state.habits,
        doneOnDate: next,
        lastSeven: state.lastSeven,
        strength: state.strength,
      ),
    );
    await _repo.setDone(habitId, state.date, done: done);
    return done;
  }

  Future<HabitEditResult> add(String rawTitle) async {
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
      ),
    );
    _reload();
    return HabitEditResult.saved;
  }

  Future<HabitEditResult> rename(String id, String rawTitle) async {
    final title = CustomHabit.cleanTitle(rawTitle);
    if (title == null) return HabitEditResult.invalidTitle;
    final habit = _find(id);
    if (habit == null) return HabitEditResult.invalidTitle;
    if (habit.title != title) await _repo.saveHabit(habit.copyWith(title: title));
    _reload();
    return HabitEditResult.saved;
  }

  /// Hides [id] (history kept). Returns it, for an undo.
  Future<CustomHabit?> archive(String id) async {
    final habit = _find(id);
    if (habit == null) return null;
    await _repo.saveHabit(habit.copyWith(archived: true));
    _reload();
    return habit;
  }

  /// Undo of [archive]; refused when 3 others are active by now.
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
