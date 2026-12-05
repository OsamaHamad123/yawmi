import 'custom_habit.dart';

/// Custom yes/no habits and their checks. Small data (≤ 3 active habits,
/// one row per done day), cached whole and pulled whole.
abstract interface class CustomHabitsRepository {
  String get userId;

  /// Fires after the cached habits or checks change. Bursty: debounce.
  Stream<void> get changes;

  /// Every cached habit, archived ones included, ordered by sort.
  List<CustomHabit> cachedHabits();

  /// Every cached check (done day) of every habit.
  List<HabitCheck> cachedChecks();

  /// Pulls both tables. Keeps the cache when offline or when the server
  /// does not have the tables yet (migration not applied).
  Future<void> refresh();

  /// Optimistic upsert (add, rename, archive).
  Future<void> saveHabit(CustomHabit habit);

  /// Marks [habitId] done / not done on [date].
  Future<void> setDone(String habitId, DateTime date, {required bool done});
}
