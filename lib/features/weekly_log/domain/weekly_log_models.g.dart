// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weekly_log_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AreaCounterEntry _$AreaCounterEntryFromJson(Map<String, dynamic> json) =>
    _AreaCounterEntry(
      userId: json['user_id'] as String,
      weekStart: const DateOnlyConverter().fromJson(
        json['week_start'] as String,
      ),
      areaId: json['area_id'] as String,
      counts:
          (json['counts'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(k, e as num),
          ) ??
          const <String, num>{},
      note: json['note'] as String?,
    );

Map<String, dynamic> _$AreaCounterEntryToJson(_AreaCounterEntry instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'week_start': const DateOnlyConverter().toJson(instance.weekStart),
      'area_id': instance.areaId,
      'counts': instance.counts,
      'note': instance.note,
    };

_WinEntry _$WinEntryFromJson(Map<String, dynamic> json) => _WinEntry(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  weekStart: const DateOnlyConverter().fromJson(json['week_start'] as String),
  text: json['text'] as String,
  sort: (json['sort'] as num?)?.toInt() ?? 1,
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
);

Map<String, dynamic> _$WinEntryToJson(_WinEntry instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'week_start': const DateOnlyConverter().toJson(instance.weekStart),
  'text': instance.text,
  'sort': instance.sort,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
};

_BodyCheckin _$BodyCheckinFromJson(Map<String, dynamic> json) => _BodyCheckin(
  userId: json['user_id'] as String,
  month: const DateOnlyConverter().fromJson(json['month'] as String),
  weightKg: (json['weight_kg'] as num?)?.toDouble(),
  waistCm: (json['waist_cm'] as num?)?.toDouble(),
  energy: (json['energy'] as num?)?.toInt(),
);

Map<String, dynamic> _$BodyCheckinToJson(_BodyCheckin instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'month': const DateOnlyConverter().toJson(instance.month),
      'weight_kg': instance.weightKg,
      'waist_cm': instance.waistCm,
      'energy': instance.energy,
    };
