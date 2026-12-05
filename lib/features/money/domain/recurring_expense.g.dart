// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_expense.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecurringExpense _$RecurringExpenseFromJson(Map<String, dynamic> json) =>
    _RecurringExpense(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency:
          $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ??
          Currency.egp,
      category:
          $enumDecodeNullable(_$ExpenseCategoryEnumMap, json['category']) ??
          ExpenseCategory.subs,
      dayOfMonth: (json['day_of_month'] as num).toInt(),
      isWork: json['is_work'] as bool? ?? false,
      lastLoggedMonth: _$JsonConverterFromJson<String, DateTime>(
        json['last_logged_month'],
        const DateOnlyConverter().fromJson,
      ),
      createdAt: const UtcDateTimeConverter().fromJson(
        json['created_at'] as String,
      ),
    );

Map<String, dynamic> _$RecurringExpenseToJson(_RecurringExpense instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'name': instance.name,
      'amount': instance.amount,
      'currency': _$CurrencyEnumMap[instance.currency]!,
      'category': _$ExpenseCategoryEnumMap[instance.category]!,
      'day_of_month': instance.dayOfMonth,
      'is_work': instance.isWork,
      'last_logged_month': _$JsonConverterToJson<String, DateTime>(
        instance.lastLoggedMonth,
        const DateOnlyConverter().toJson,
      ),
      'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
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

Value? _$JsonConverterFromJson<Json, Value>(
  Object? json,
  Value? Function(Json json) fromJson,
) => json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);
