// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  userId: json['user_id'] as String,
  displayName: json['display_name'] as String?,
  programStart: const DateOnlyConverter().fromJson(
    json['program_start'] as String,
  ),
  city: json['city'] as String? ?? 'Cairo',
  usdEgpRate: (json['usd_egp_rate'] as num?)?.toDouble(),
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'user_id': instance.userId,
  'display_name': instance.displayName,
  'program_start': const DateOnlyConverter().toJson(instance.programStart),
  'city': instance.city,
  'usd_egp_rate': instance.usdEgpRate,
};
