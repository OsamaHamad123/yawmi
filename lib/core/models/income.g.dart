// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'income.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Income _$IncomeFromJson(Map<String, dynamic> json) => _Income(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  amount: (json['amount'] as num).toDouble(),
  currency:
      $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ?? Currency.usd,
  source: $enumDecode(_$IncomeSourceEnumMap, json['source']),
  note: json['note'] as String?,
  allocation: (json['allocation'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, (e as num).toDouble()),
  ),
);

Map<String, dynamic> _$IncomeToJson(_Income instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'date': const DateOnlyConverter().toJson(instance.date),
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'amount': instance.amount,
  'currency': _$CurrencyEnumMap[instance.currency]!,
  'source': _$IncomeSourceEnumMap[instance.source]!,
  'note': instance.note,
  'allocation': instance.allocation,
};

const _$CurrencyEnumMap = {Currency.egp: 'EGP', Currency.usd: 'USD'};

const _$IncomeSourceEnumMap = {
  IncomeSource.friend: 'friend',
  IncomeSource.ownClient: 'own_client',
  IncomeSource.retainer: 'retainer',
  IncomeSource.hourly: 'hourly',
  IncomeSource.other: 'other',
};
