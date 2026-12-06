// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monthly_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MonthlyReview _$MonthlyReviewFromJson(Map<String, dynamic> json) =>
    _MonthlyReview(
      userId: json['user_id'] as String,
      month: const DateOnlyConverter().fromJson(json['month'] as String),
      ratings:
          (json['ratings'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(k, (e as num).toInt()),
          ) ??
          const <String, int>{},
      best: json['best'] as String?,
      oneChange: json['one_change'] as String?,
    );

Map<String, dynamic> _$MonthlyReviewToJson(_MonthlyReview instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'month': const DateOnlyConverter().toJson(instance.month),
      'ratings': instance.ratings,
      'best': instance.best,
      'one_change': instance.oneChange,
    };
