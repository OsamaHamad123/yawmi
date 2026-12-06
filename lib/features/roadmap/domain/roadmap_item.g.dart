// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'roadmap_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RoadmapItem _$RoadmapItemFromJson(Map<String, dynamic> json) => _RoadmapItem(
  id: json['id'] as String,
  areaId: json['area_id'] as String,
  kind: $enumDecode(_$RoadmapKindEnumMap, json['kind']),
  period: (json['period'] as num?)?.toInt(),
  title: json['title'] as String,
  how: json['how'] as String?,
  doneCriteria: json['done_criteria'] as String?,
  extra: json['extra'] as String?,
  sort: (json['sort'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$RoadmapItemToJson(_RoadmapItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'area_id': instance.areaId,
      'kind': _$RoadmapKindEnumMap[instance.kind]!,
      'period': instance.period,
      'title': instance.title,
      'how': instance.how,
      'done_criteria': instance.doneCriteria,
      'extra': instance.extra,
      'sort': instance.sort,
    };

const _$RoadmapKindEnumMap = {
  RoadmapKind.week: 'week',
  RoadmapKind.month: 'month',
  RoadmapKind.milestone: 'milestone',
};
