import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'custom_habit.freezed.dart';
part 'custom_habit.g.dart';

/// A habit the user defined himself (02-features B12): one row of
/// `habits` (migration 20261208000300; [weekdays] and [target] from
/// 20261210000200, see [gatedColumns]). Yes/no by default; a count habit
/// when it has a [target] ("10 pages").
/// Cache: LocalStore box `habits`, key = id.
@freezed
abstract class CustomHabit with _$CustomHabit {
  const factory CustomHabit({
    required String id,
    required String userId,

    /// What the tile says ("أذكار الصباح"), <= [maxTitleLength].
    required String title,
    @Default(0) int sort,

    /// Hidden from Today / Settings, history kept (doesn't count against
    /// [maxActive]).
    @Default(false) bool archived,
    @UtcDateTimeConverter() required DateTime createdAt,

    /// Days the habit is due, bit = [weekdayBit] (Sunday 1 .. Saturday 64,
    /// like Postgres `extract(dow)`). [everyDay] by default. A day outside
    /// the mask is hidden on Today and never counts as missed.
    @Default(CustomHabit.everyDay) int weekdays,

    /// Null = yes/no. Else a count habit, done on a day once its
    /// [HabitCheck.count] reaches it.
    int? target,
  }) = _CustomHabit;

  const CustomHabit._();

  factory CustomHabit.fromJson(Map<String, dynamic> json) => _$CustomHabitFromJson(json);

  /// Hard cap on active habits: a few own habits, not a Notion.
  static const maxActive = 5;

  /// All seven days.
  static const everyDay = 127;

  /// Same limit as the DB check constraint.
  static const maxTarget = 999;

  /// Columns of migration 20261210000200: until it is applied the server
  /// rejects them, so they travel in their own op tagged `requiresColumn`.
  static const gatedColumns = ['weekdays', 'target'];

  /// The [weekdays] bit of [date]'s weekday (Sunday = 1 … Saturday = 64).
  static int weekdayBit(DateTime date) => 1 << (date.weekday % 7);

  /// Due on [date] (its weekday is in [weekdays]).
  bool dueOn(DateTime date) => weekdays & weekdayBit(date) != 0;

  bool get isCount => target != null;

  bool get hasSchedule => weekdays != everyDay || target != null;

  /// Whether [check] (this habit, one day) counts as done: any row for a
  /// yes/no habit; count >= [target] for a count habit (a row without a
  /// count, written before migration 20261210000200, counts as done).
  bool isDone(HabitCheck? check) {
    if (check == null) return false;
    final t = target;
    return t == null || (check.count ?? t) >= t;
  }

  /// Same limit as the DB check constraint.
  static const maxTitleLength = 40;

  /// The trimmed title, or null when it is empty or too long.
  static String? cleanTitle(String raw) {
    final t = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty || t.length > maxTitleLength) return null;
    return t;
  }
}

/// "Habit [habitId] was done on [date]": one row of `habit_checks`.
/// No row = not done. For a count habit, [count] is how many were done
/// (migration 20261210000200; null = done, yes/no).
/// Cache: box `habit_checks`, key = [cacheKey].
@freezed
abstract class HabitCheck with _$HabitCheck {
  const factory HabitCheck({
    required String userId,
    required String habitId,
    @DateOnlyConverter() required DateTime date,
    int? count,
  }) = _HabitCheck;

  const HabitCheck._();

  factory HabitCheck.fromJson(Map<String, dynamic> json) => _$HabitCheckFromJson(json);

  static String keyOf(String habitId, DateTime date) => '$habitId|${Dates.key(date)}';

  String get cacheKey => keyOf(habitId, date);
}
