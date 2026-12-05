// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'income.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Income {

 String get id; String get userId;@DateOnlyConverter() DateTime get date;@UtcDateTimeConverter() DateTime get createdAt; double get amount; Currency get currency; IncomeSource get source; String? get note;/// How this income was split into envelopes (J4), in its own currency,
/// e.g. `{"savings": 75, "debt": 50, "work": 15, "vault": 360}`.
/// Null = not split. Bookkeeping only: no money moves. Column added by
/// migration 20261207000300, synced in its own op (see
/// SupabaseMoneyRepository.setAllocation).
 Map<String, double>? get allocation;
/// Create a copy of Income
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IncomeCopyWith<Income> get copyWith => _$IncomeCopyWithImpl<Income>(this as Income, _$identity);

  /// Serializes this Income to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Income&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.date, date) || other.date == date)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.source, source) || other.source == source)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.allocation, allocation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,date,createdAt,amount,currency,source,note,const DeepCollectionEquality().hash(allocation));

@override
String toString() {
  return 'Income(id: $id, userId: $userId, date: $date, createdAt: $createdAt, amount: $amount, currency: $currency, source: $source, note: $note, allocation: $allocation)';
}


}

/// @nodoc
abstract mixin class $IncomeCopyWith<$Res>  {
  factory $IncomeCopyWith(Income value, $Res Function(Income) _then) = _$IncomeCopyWithImpl;
@useResult
$Res call({
 String id, String userId,@DateOnlyConverter() DateTime date,@UtcDateTimeConverter() DateTime createdAt, double amount, Currency currency, IncomeSource source, String? note, Map<String, double>? allocation
});




}
/// @nodoc
class _$IncomeCopyWithImpl<$Res>
    implements $IncomeCopyWith<$Res> {
  _$IncomeCopyWithImpl(this._self, this._then);

  final Income _self;
  final $Res Function(Income) _then;

/// Create a copy of Income
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? date = null,Object? createdAt = null,Object? amount = null,Object? currency = null,Object? source = null,Object? note = freezed,Object? allocation = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomeSource,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,allocation: freezed == allocation ? _self.allocation : allocation // ignore: cast_nullable_to_non_nullable
as Map<String, double>?,
  ));
}

}


/// Adds pattern-matching-related methods to [Income].
extension IncomePatterns on Income {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Income value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Income() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Income value)  $default,){
final _that = this;
switch (_that) {
case _Income():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Income value)?  $default,){
final _that = this;
switch (_that) {
case _Income() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId, @DateOnlyConverter()  DateTime date, @UtcDateTimeConverter()  DateTime createdAt,  double amount,  Currency currency,  IncomeSource source,  String? note,  Map<String, double>? allocation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Income() when $default != null:
return $default(_that.id,_that.userId,_that.date,_that.createdAt,_that.amount,_that.currency,_that.source,_that.note,_that.allocation);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId, @DateOnlyConverter()  DateTime date, @UtcDateTimeConverter()  DateTime createdAt,  double amount,  Currency currency,  IncomeSource source,  String? note,  Map<String, double>? allocation)  $default,) {final _that = this;
switch (_that) {
case _Income():
return $default(_that.id,_that.userId,_that.date,_that.createdAt,_that.amount,_that.currency,_that.source,_that.note,_that.allocation);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId, @DateOnlyConverter()  DateTime date, @UtcDateTimeConverter()  DateTime createdAt,  double amount,  Currency currency,  IncomeSource source,  String? note,  Map<String, double>? allocation)?  $default,) {final _that = this;
switch (_that) {
case _Income() when $default != null:
return $default(_that.id,_that.userId,_that.date,_that.createdAt,_that.amount,_that.currency,_that.source,_that.note,_that.allocation);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Income extends Income {
  const _Income({required this.id, required this.userId, @DateOnlyConverter() required this.date, @UtcDateTimeConverter() required this.createdAt, required this.amount, this.currency = Currency.usd, required this.source, this.note, this.allocation}): super._();
  factory _Income.fromJson(Map<String, dynamic> json) => _$IncomeFromJson(json);

@override final  String id;
@override final  String userId;
@override@DateOnlyConverter() final  DateTime date;
@override@UtcDateTimeConverter() final  DateTime createdAt;
@override final  double amount;
@override@JsonKey() final  Currency currency;
@override final  IncomeSource source;
@override final  String? note;
/// How this income was split into envelopes (J4), in its own currency,
/// e.g. `{"savings": 75, "debt": 50, "work": 15, "vault": 360}`.
/// Null = not split. Bookkeeping only: no money moves. Column added by
/// migration 20261207000300, synced in its own op (see
/// SupabaseMoneyRepository.setAllocation).
@override final  Map<String, double>? allocation;

/// Create a copy of Income
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IncomeCopyWith<_Income> get copyWith => __$IncomeCopyWithImpl<_Income>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IncomeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Income&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.date, date) || other.date == date)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.source, source) || other.source == source)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.allocation, allocation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,date,createdAt,amount,currency,source,note,const DeepCollectionEquality().hash(allocation));

@override
String toString() {
  return 'Income(id: $id, userId: $userId, date: $date, createdAt: $createdAt, amount: $amount, currency: $currency, source: $source, note: $note, allocation: $allocation)';
}


}

/// @nodoc
abstract mixin class _$IncomeCopyWith<$Res> implements $IncomeCopyWith<$Res> {
  factory _$IncomeCopyWith(_Income value, $Res Function(_Income) _then) = __$IncomeCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId,@DateOnlyConverter() DateTime date,@UtcDateTimeConverter() DateTime createdAt, double amount, Currency currency, IncomeSource source, String? note, Map<String, double>? allocation
});




}
/// @nodoc
class __$IncomeCopyWithImpl<$Res>
    implements _$IncomeCopyWith<$Res> {
  __$IncomeCopyWithImpl(this._self, this._then);

  final _Income _self;
  final $Res Function(_Income) _then;

/// Create a copy of Income
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? date = null,Object? createdAt = null,Object? amount = null,Object? currency = null,Object? source = null,Object? note = freezed,Object? allocation = freezed,}) {
  return _then(_Income(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IncomeSource,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,allocation: freezed == allocation ? _self.allocation : allocation // ignore: cast_nullable_to_non_nullable
as Map<String, double>?,
  ));
}


}

// dart format on
