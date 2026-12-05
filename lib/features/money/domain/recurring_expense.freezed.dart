// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recurring_expense.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecurringExpense {

 String get id; String get userId; String get name; double get amount; Currency get currency; ExpenseCategory get category;/// 1..31; in a shorter month it is due on the last day.
 int get dayOfMonth;/// The logged expense is a work expense (J6), e.g. Claude.
 bool get isWork;/// First day of the last month it was logged (or skipped) for.
@DateOnlyConverter() DateTime? get lastLoggedMonth;@UtcDateTimeConverter() DateTime get createdAt;
/// Create a copy of RecurringExpense
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringExpenseCopyWith<RecurringExpense> get copyWith => _$RecurringExpenseCopyWithImpl<RecurringExpense>(this as RecurringExpense, _$identity);

  /// Serializes this RecurringExpense to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringExpense&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.category, category) || other.category == category)&&(identical(other.dayOfMonth, dayOfMonth) || other.dayOfMonth == dayOfMonth)&&(identical(other.isWork, isWork) || other.isWork == isWork)&&(identical(other.lastLoggedMonth, lastLoggedMonth) || other.lastLoggedMonth == lastLoggedMonth)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,amount,currency,category,dayOfMonth,isWork,lastLoggedMonth,createdAt);

@override
String toString() {
  return 'RecurringExpense(id: $id, userId: $userId, name: $name, amount: $amount, currency: $currency, category: $category, dayOfMonth: $dayOfMonth, isWork: $isWork, lastLoggedMonth: $lastLoggedMonth, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $RecurringExpenseCopyWith<$Res>  {
  factory $RecurringExpenseCopyWith(RecurringExpense value, $Res Function(RecurringExpense) _then) = _$RecurringExpenseCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String name, double amount, Currency currency, ExpenseCategory category, int dayOfMonth, bool isWork,@DateOnlyConverter() DateTime? lastLoggedMonth,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class _$RecurringExpenseCopyWithImpl<$Res>
    implements $RecurringExpenseCopyWith<$Res> {
  _$RecurringExpenseCopyWithImpl(this._self, this._then);

  final RecurringExpense _self;
  final $Res Function(RecurringExpense) _then;

/// Create a copy of RecurringExpense
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? amount = null,Object? currency = null,Object? category = null,Object? dayOfMonth = null,Object? isWork = null,Object? lastLoggedMonth = freezed,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as ExpenseCategory,dayOfMonth: null == dayOfMonth ? _self.dayOfMonth : dayOfMonth // ignore: cast_nullable_to_non_nullable
as int,isWork: null == isWork ? _self.isWork : isWork // ignore: cast_nullable_to_non_nullable
as bool,lastLoggedMonth: freezed == lastLoggedMonth ? _self.lastLoggedMonth : lastLoggedMonth // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [RecurringExpense].
extension RecurringExpensePatterns on RecurringExpense {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringExpense value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringExpense() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringExpense value)  $default,){
final _that = this;
switch (_that) {
case _RecurringExpense():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringExpense value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringExpense() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String name,  double amount,  Currency currency,  ExpenseCategory category,  int dayOfMonth,  bool isWork, @DateOnlyConverter()  DateTime? lastLoggedMonth, @UtcDateTimeConverter()  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringExpense() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.amount,_that.currency,_that.category,_that.dayOfMonth,_that.isWork,_that.lastLoggedMonth,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String name,  double amount,  Currency currency,  ExpenseCategory category,  int dayOfMonth,  bool isWork, @DateOnlyConverter()  DateTime? lastLoggedMonth, @UtcDateTimeConverter()  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _RecurringExpense():
return $default(_that.id,_that.userId,_that.name,_that.amount,_that.currency,_that.category,_that.dayOfMonth,_that.isWork,_that.lastLoggedMonth,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String name,  double amount,  Currency currency,  ExpenseCategory category,  int dayOfMonth,  bool isWork, @DateOnlyConverter()  DateTime? lastLoggedMonth, @UtcDateTimeConverter()  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _RecurringExpense() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.amount,_that.currency,_that.category,_that.dayOfMonth,_that.isWork,_that.lastLoggedMonth,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecurringExpense implements RecurringExpense {
  const _RecurringExpense({required this.id, required this.userId, required this.name, required this.amount, this.currency = Currency.egp, this.category = ExpenseCategory.subs, required this.dayOfMonth, this.isWork = false, @DateOnlyConverter() this.lastLoggedMonth, @UtcDateTimeConverter() required this.createdAt});
  factory _RecurringExpense.fromJson(Map<String, dynamic> json) => _$RecurringExpenseFromJson(json);

@override final  String id;
@override final  String userId;
@override final  String name;
@override final  double amount;
@override@JsonKey() final  Currency currency;
@override@JsonKey() final  ExpenseCategory category;
/// 1..31; in a shorter month it is due on the last day.
@override final  int dayOfMonth;
/// The logged expense is a work expense (J6), e.g. Claude.
@override@JsonKey() final  bool isWork;
/// First day of the last month it was logged (or skipped) for.
@override@DateOnlyConverter() final  DateTime? lastLoggedMonth;
@override@UtcDateTimeConverter() final  DateTime createdAt;

/// Create a copy of RecurringExpense
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringExpenseCopyWith<_RecurringExpense> get copyWith => __$RecurringExpenseCopyWithImpl<_RecurringExpense>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecurringExpenseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringExpense&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.category, category) || other.category == category)&&(identical(other.dayOfMonth, dayOfMonth) || other.dayOfMonth == dayOfMonth)&&(identical(other.isWork, isWork) || other.isWork == isWork)&&(identical(other.lastLoggedMonth, lastLoggedMonth) || other.lastLoggedMonth == lastLoggedMonth)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,amount,currency,category,dayOfMonth,isWork,lastLoggedMonth,createdAt);

@override
String toString() {
  return 'RecurringExpense(id: $id, userId: $userId, name: $name, amount: $amount, currency: $currency, category: $category, dayOfMonth: $dayOfMonth, isWork: $isWork, lastLoggedMonth: $lastLoggedMonth, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$RecurringExpenseCopyWith<$Res> implements $RecurringExpenseCopyWith<$Res> {
  factory _$RecurringExpenseCopyWith(_RecurringExpense value, $Res Function(_RecurringExpense) _then) = __$RecurringExpenseCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String name, double amount, Currency currency, ExpenseCategory category, int dayOfMonth, bool isWork,@DateOnlyConverter() DateTime? lastLoggedMonth,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class __$RecurringExpenseCopyWithImpl<$Res>
    implements _$RecurringExpenseCopyWith<$Res> {
  __$RecurringExpenseCopyWithImpl(this._self, this._then);

  final _RecurringExpense _self;
  final $Res Function(_RecurringExpense) _then;

/// Create a copy of RecurringExpense
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? amount = null,Object? currency = null,Object? category = null,Object? dayOfMonth = null,Object? isWork = null,Object? lastLoggedMonth = freezed,Object? createdAt = null,}) {
  return _then(_RecurringExpense(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as ExpenseCategory,dayOfMonth: null == dayOfMonth ? _self.dayOfMonth : dayOfMonth // ignore: cast_nullable_to_non_nullable
as int,isWork: null == isWork ? _self.isWork : isWork // ignore: cast_nullable_to_non_nullable
as bool,lastLoggedMonth: freezed == lastLoggedMonth ? _self.lastLoggedMonth : lastLoggedMonth // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
