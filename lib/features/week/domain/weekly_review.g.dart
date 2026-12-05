// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weekly_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WeeklyReview _$WeeklyReviewFromJson(Map<String, dynamic> json) =>
    _WeeklyReview(
      userId: json['user_id'] as String,
      weekStart: const DateOnlyConverter().fromJson(
        json['week_start'] as String,
      ),
      summary: json['summary'] as String?,
      wins: json['wins'] as String?,
      nextFocus: json['next_focus'] as String?,
      writtenBy: json['written_by'] as String? ?? 'claude',
    );

Map<String, dynamic> _$WeeklyReviewToJson(_WeeklyReview instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'week_start': const DateOnlyConverter().toJson(instance.weekStart),
      'summary': instance.summary,
      'wins': instance.wins,
      'next_focus': instance.nextFocus,
      'written_by': instance.writtenBy,
    };
