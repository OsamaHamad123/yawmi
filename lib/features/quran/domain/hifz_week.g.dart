// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hifz_week.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HifzWeek _$HifzWeekFromJson(Map<String, dynamic> json) => _HifzWeek(
  userId: json['user_id'] as String,
  weekStart: const DateOnlyConverter().fromJson(json['week_start'] as String),
  surah: (json['surah'] as num).toInt(),
  newLines: (json['new_lines'] as num?)?.toInt() ?? 0,
  reviewWeek: json['review_week'] as bool? ?? false,
  note: json['note'] as String?,
);

Map<String, dynamic> _$HifzWeekToJson(_HifzWeek instance) => <String, dynamic>{
  'user_id': instance.userId,
  'week_start': const DateOnlyConverter().toJson(instance.weekStart),
  'surah': instance.surah,
  'new_lines': instance.newLines,
  'review_week': instance.reviewWeek,
  'note': instance.note,
};
