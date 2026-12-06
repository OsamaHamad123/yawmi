// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'week_focus.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WeekFocus _$WeekFocusFromJson(Map<String, dynamic> json) => _WeekFocus(
  userId: json['user_id'] as String,
  weekStart: const DateOnlyConverter().fromJson(json['week_start'] as String),
  focusItemIds:
      (json['focus_item_ids'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$WeekFocusToJson(_WeekFocus instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'week_start': const DateOnlyConverter().toJson(instance.weekStart),
      'focus_item_ids': instance.focusItemIds,
    };
