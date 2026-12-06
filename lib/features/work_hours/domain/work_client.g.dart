// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work_client.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WorkClient _$WorkClientFromJson(Map<String, dynamic> json) => _WorkClient(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  name: json['name'] as String,
  hourlyRate: (json['hourly_rate'] as num?)?.toDouble(),
  currency:
      $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ?? Currency.usd,
  active: json['active'] as bool? ?? true,
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
);

Map<String, dynamic> _$WorkClientToJson(_WorkClient instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'name': instance.name,
      'hourly_rate': instance.hourlyRate,
      'currency': _$CurrencyEnumMap[instance.currency]!,
      'active': instance.active,
      'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
    };

const _$CurrencyEnumMap = {Currency.egp: 'EGP', Currency.usd: 'USD'};
