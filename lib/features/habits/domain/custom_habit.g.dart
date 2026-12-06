// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'custom_habit.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CustomHabit _$CustomHabitFromJson(Map<String, dynamic> json) => _CustomHabit(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  title: json['title'] as String,
  sort: (json['sort'] as num?)?.toInt() ?? 0,
  archived: json['archived'] as bool? ?? false,
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  weekdays: (json['weekdays'] as num?)?.toInt() ?? CustomHabit.everyDay,
  target: (json['target'] as num?)?.toInt(),
);

Map<String, dynamic> _$CustomHabitToJson(_CustomHabit instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'title': instance.title,
      'sort': instance.sort,
      'archived': instance.archived,
      'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
      'weekdays': instance.weekdays,
      'target': instance.target,
    };

_HabitCheck _$HabitCheckFromJson(Map<String, dynamic> json) => _HabitCheck(
  userId: json['user_id'] as String,
  habitId: json['habit_id'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  count: (json['count'] as num?)?.toInt(),
);

Map<String, dynamic> _$HabitCheckToJson(_HabitCheck instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'habit_id': instance.habitId,
      'date': const DateOnlyConverter().toJson(instance.date),
      'count': instance.count,
    };
