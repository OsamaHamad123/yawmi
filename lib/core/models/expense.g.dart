// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Expense _$ExpenseFromJson(Map<String, dynamic> json) => _Expense(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  amount: (json['amount'] as num).toDouble(),
  currency:
      $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ?? Currency.egp,
  category: $enumDecode(_$ExpenseCategoryEnumMap, json['category']),
  note: json['note'] as String?,
  isWork: json['is_work'] as bool? ?? false,
);

Map<String, dynamic> _$ExpenseToJson(_Expense instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'date': const DateOnlyConverter().toJson(instance.date),
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'amount': instance.amount,
  'currency': _$CurrencyEnumMap[instance.currency]!,
  'category': _$ExpenseCategoryEnumMap[instance.category]!,
  'note': instance.note,
  'is_work': instance.isWork,
};

const _$CurrencyEnumMap = {Currency.egp: 'EGP', Currency.usd: 'USD'};

const _$ExpenseCategoryEnumMap = {
  ExpenseCategory.food: 'food',
  ExpenseCategory.coffee: 'coffee',
  ExpenseCategory.transport: 'transport',
  ExpenseCategory.subs: 'subs',
  ExpenseCategory.wife: 'wife',
  ExpenseCategory.clothes: 'clothes',
  ExpenseCategory.outing: 'outing',
  ExpenseCategory.tools: 'tools',
  ExpenseCategory.other: 'other',
};
