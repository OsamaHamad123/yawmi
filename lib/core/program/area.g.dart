// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Area _$AreaFromJson(Map<String, dynamic> json) => _Area(
  id: json['id'] as String,
  nameAr: json['name_ar'] as String,
  sort: (json['sort'] as num).toInt(),
  phaseStart: (json['phase_start'] as num).toInt(),
  color: json['color'] as String?,
);

Map<String, dynamic> _$AreaToJson(_Area instance) => <String, dynamic>{
  'id': instance.id,
  'name_ar': instance.nameAr,
  'sort': instance.sort,
  'phase_start': instance.phaseStart,
  'color': instance.color,
};
