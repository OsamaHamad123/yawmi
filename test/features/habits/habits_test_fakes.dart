import 'dart:async';

import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';
import 'package:yawmi/features/habits/domain/custom_habits_repository.dart';

/// In-memory [CustomHabitsRepository]: writes fire [changes] like the cache.
class FakeCustomHabitsRepository implements CustomHabitsRepository {
  FakeCustomHabitsRepository({
    List<CustomHabit> habits = const [],
    List<HabitCheck> checks = const [],
  }) : habits = {for (final h in habits) h.id: h},
       checks = {for (final c in checks) c.cacheKey: c};

  final Map<String, CustomHabit> habits;
  final Map<String, HabitCheck> checks;
  final _changes = StreamController<void>.broadcast();
  int refreshes = 0;

  @override
  String get userId => 'u';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<CustomHabit> cachedHabits() =>
      habits.values.toList()..sort((a, b) => a.sort.compareTo(b.sort));

  @override
  List<HabitCheck> cachedChecks() => checks.values.toList();

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<void> saveHabit(CustomHabit habit) async {
    habits[habit.id] = habit;
    _changes.add(null);
  }

  @override
  Future<void> setDone(String habitId, DateTime date, {required bool done}) async {
    final c = HabitCheck(userId: userId, habitId: habitId, date: Dates.dateOnly(date));
    done ? checks[c.cacheKey] = c : checks.remove(c.cacheKey);
    _changes.add(null);
  }

  @override
  Future<void> setCount(String habitId, DateTime date, int count, {required int target}) async {
    final c = HabitCheck(
      userId: userId,
      habitId: habitId,
      date: Dates.dateOnly(date),
      count: count,
    );
    count > 0 ? checks[c.cacheKey] = c : checks.remove(c.cacheKey);
    _changes.add(null);
  }
}

CustomHabit habit(
  String id, {
  int sort = 0,
  bool archived = false,
  DateTime? createdAt,
  int weekdays = CustomHabit.everyDay,
  int? target,
}) => CustomHabit(
  id: id,
  userId: 'u',
  title: 'عادة $id',
  sort: sort,
  archived: archived,
  createdAt: createdAt ?? DateTime(2026, 12),
  weekdays: weekdays,
  target: target,
);

HabitCheck check(String habitId, DateTime date, {int? count}) =>
    HabitCheck(userId: 'u', habitId: habitId, date: date, count: count);
