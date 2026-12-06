// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WorkSession _$WorkSessionFromJson(Map<String, dynamic> json) => _WorkSession(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  clientId: json['client_id'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  minutes: (json['minutes'] as num).toInt(),
  note: json['note'] as String?,
  billedAt: const NullableUtcDateTimeConverter().fromJson(
    json['billed_at'] as String?,
  ),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
);

Map<String, dynamic> _$WorkSessionToJson(
  _WorkSession instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'client_id': instance.clientId,
  'date': const DateOnlyConverter().toJson(instance.date),
  'minutes': instance.minutes,
  'note': instance.note,
  'billed_at': const NullableUtcDateTimeConverter().toJson(instance.billedAt),
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
};
