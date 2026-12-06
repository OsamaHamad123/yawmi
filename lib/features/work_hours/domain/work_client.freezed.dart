// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'work_client.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WorkClient {

 String get id; String get userId; String get name;/// Per hour, in [currency]. Null = not set (hours still count).
 double? get hourlyRate; Currency get currency;/// False = hidden from Today; its history stays.
 bool get active;@UtcDateTimeConverter() DateTime get createdAt;
/// Create a copy of WorkClient
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkClientCopyWith<WorkClient> get copyWith => _$WorkClientCopyWithImpl<WorkClient>(this as WorkClient, _$identity);

  /// Serializes this WorkClient to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkClient&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.hourlyRate, hourlyRate) || other.hourlyRate == hourlyRate)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.active, active) || other.active == active)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,hourlyRate,currency,active,createdAt);

@override
String toString() {
  return 'WorkClient(id: $id, userId: $userId, name: $name, hourlyRate: $hourlyRate, currency: $currency, active: $active, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $WorkClientCopyWith<$Res>  {
  factory $WorkClientCopyWith(WorkClient value, $Res Function(WorkClient) _then) = _$WorkClientCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String name, double? hourlyRate, Currency currency, bool active,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class _$WorkClientCopyWithImpl<$Res>
    implements $WorkClientCopyWith<$Res> {
  _$WorkClientCopyWithImpl(this._self, this._then);

  final WorkClient _self;
  final $Res Function(WorkClient) _then;

/// Create a copy of WorkClient
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? hourlyRate = freezed,Object? currency = null,Object? active = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hourlyRate: freezed == hourlyRate ? _self.hourlyRate : hourlyRate // ignore: cast_nullable_to_non_nullable
as double?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkClient].
extension WorkClientPatterns on WorkClient {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkClient value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkClient() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkClient value)  $default,){
final _that = this;
switch (_that) {
case _WorkClient():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkClient value)?  $default,){
final _that = this;
switch (_that) {
case _WorkClient() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String name,  double? hourlyRate,  Currency currency,  bool active, @UtcDateTimeConverter()  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkClient() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.hourlyRate,_that.currency,_that.active,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String name,  double? hourlyRate,  Currency currency,  bool active, @UtcDateTimeConverter()  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _WorkClient():
return $default(_that.id,_that.userId,_that.name,_that.hourlyRate,_that.currency,_that.active,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String name,  double? hourlyRate,  Currency currency,  bool active, @UtcDateTimeConverter()  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _WorkClient() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.hourlyRate,_that.currency,_that.active,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WorkClient implements WorkClient {
  const _WorkClient({required this.id, required this.userId, required this.name, this.hourlyRate, this.currency = Currency.usd, this.active = true, @UtcDateTimeConverter() required this.createdAt});
  factory _WorkClient.fromJson(Map<String, dynamic> json) => _$WorkClientFromJson(json);

@override final  String id;
@override final  String userId;
@override final  String name;
/// Per hour, in [currency]. Null = not set (hours still count).
@override final  double? hourlyRate;
@override@JsonKey() final  Currency currency;
/// False = hidden from Today; its history stays.
@override@JsonKey() final  bool active;
@override@UtcDateTimeConverter() final  DateTime createdAt;

/// Create a copy of WorkClient
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkClientCopyWith<_WorkClient> get copyWith => __$WorkClientCopyWithImpl<_WorkClient>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkClientToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkClient&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.hourlyRate, hourlyRate) || other.hourlyRate == hourlyRate)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.active, active) || other.active == active)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,hourlyRate,currency,active,createdAt);

@override
String toString() {
  return 'WorkClient(id: $id, userId: $userId, name: $name, hourlyRate: $hourlyRate, currency: $currency, active: $active, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$WorkClientCopyWith<$Res> implements $WorkClientCopyWith<$Res> {
  factory _$WorkClientCopyWith(_WorkClient value, $Res Function(_WorkClient) _then) = __$WorkClientCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String name, double? hourlyRate, Currency currency, bool active,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class __$WorkClientCopyWithImpl<$Res>
    implements _$WorkClientCopyWith<$Res> {
  __$WorkClientCopyWithImpl(this._self, this._then);

  final _WorkClient _self;
  final $Res Function(_WorkClient) _then;

/// Create a copy of WorkClient
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? hourlyRate = freezed,Object? currency = null,Object? active = null,Object? createdAt = null,}) {
  return _then(_WorkClient(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hourlyRate: freezed == hourlyRate ? _self.hourlyRate : hourlyRate // ignore: cast_nullable_to_non_nullable
as double?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
