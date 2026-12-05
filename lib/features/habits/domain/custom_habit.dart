import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'custom_habit.freezed.dart';
part 'custom_habit.g.dart';

/// A yes/no habit the user defined himself (02-features B12): one row of
/// `habits` (migration 20261208000300).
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
  }) = _CustomHabit;

  const CustomHabit._();

  factory CustomHabit.fromJson(Map<String, dynamic> json) => _$CustomHabitFromJson(json);

  /// Hard cap on active habits: a few own habits, not a Notion.
  static const maxActive = 3;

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
/// No row = not done. Cache: box `habit_checks`, key = [cacheKey].
@freezed
abstract class HabitCheck with _$HabitCheck {
  const factory HabitCheck({
    required String userId,
    required String habitId,
    @DateOnlyConverter() required DateTime date,
  }) = _HabitCheck;

  const HabitCheck._();

  factory HabitCheck.fromJson(Map<String, dynamic> json) => _$HabitCheckFromJson(json);

  static String keyOf(String habitId, DateTime date) => '$habitId|${Dates.key(date)}';

  String get cacheKey => keyOf(habitId, date);
}
