// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Task _$TaskFromJson(Map<String, dynamic> json) => _Task(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  areaId: json['area_id'] as String?,
  weekStart: const DateOnlyConverter().fromJson(json['week_start'] as String),
  title: json['title'] as String,
  details: json['details'] as String?,
  done: json['done'] as bool? ?? false,
  doneAt: const NullableUtcDateTimeConverter().fromJson(
    json['done_at'] as String?,
  ),
  source:
      $enumDecodeNullable(_$TaskSourceEnumMap, json['source']) ??
      TaskSource.user,
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
);

Map<String, dynamic> _$TaskToJson(_Task instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'area_id': instance.areaId,
  'week_start': const DateOnlyConverter().toJson(instance.weekStart),
  'title': instance.title,
  'details': instance.details,
  'done': instance.done,
  'done_at': const NullableUtcDateTimeConverter().toJson(instance.doneAt),
  'source': _$TaskSourceEnumMap[instance.source]!,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
};

const _$TaskSourceEnumMap = {
  TaskSource.user: 'user',
  TaskSource.claude: 'claude',
};
