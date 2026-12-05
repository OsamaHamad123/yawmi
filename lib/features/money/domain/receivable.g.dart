// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receivable.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Receivable _$ReceivableFromJson(Map<String, dynamic> json) => _Receivable(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  amount: (json['amount'] as num).toDouble(),
  currency:
      $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ?? Currency.usd,
  fromWhom: json['from_whom'] as String,
  expectedOn: _$JsonConverterFromJson<String, DateTime>(
    json['expected_on'],
    const DateOnlyConverter().fromJson,
  ),
  lastFollowUpOn: _$JsonConverterFromJson<String, DateTime>(
    json['last_follow_up_on'],
    const DateOnlyConverter().fromJson,
  ),
  note: json['note'] as String?,
  status:
      $enumDecodeNullable(_$ReceivableStatusEnumMap, json['status']) ??
      ReceivableStatus.open,
  paidOn: _$JsonConverterFromJson<String, DateTime>(
    json['paid_on'],
    const DateOnlyConverter().fromJson,
  ),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
);

Map<String, dynamic> _$ReceivableToJson(_Receivable instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'amount': instance.amount,
      'currency': _$CurrencyEnumMap[instance.currency]!,
      'from_whom': instance.fromWhom,
      'expected_on': _$JsonConverterToJson<String, DateTime>(
        instance.expectedOn,
        const DateOnlyConverter().toJson,
      ),
      'last_follow_up_on': _$JsonConverterToJson<String, DateTime>(
        instance.lastFollowUpOn,
        const DateOnlyConverter().toJson,
      ),
      'note': instance.note,
      'status': _$ReceivableStatusEnumMap[instance.status]!,
      'paid_on': _$JsonConverterToJson<String, DateTime>(
        instance.paidOn,
        const DateOnlyConverter().toJson,
      ),
      'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
    };

const _$CurrencyEnumMap = {Currency.egp: 'EGP', Currency.usd: 'USD'};

Value? _$JsonConverterFromJson<Json, Value>(
  Object? json,
  Value? Function(Json json) fromJson,
) => json == null ? null : fromJson(json as Json);

const _$ReceivableStatusEnumMap = {
  ReceivableStatus.open: 'open',
  ReceivableStatus.paid: 'paid',
};

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);
