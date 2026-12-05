// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'week_focus.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WeekFocus {

 String get userId;@DateOnlyConverter() DateTime get weekStart;/// `roadmap_items.id`, in the order picked.
 List<String> get focusItemIds;
/// Create a copy of WeekFocus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeekFocusCopyWith<WeekFocus> get copyWith => _$WeekFocusCopyWithImpl<WeekFocus>(this as WeekFocus, _$identity);

  /// Serializes this WeekFocus to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeekFocus&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&const DeepCollectionEquality().equals(other.focusItemIds, focusItemIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,const DeepCollectionEquality().hash(focusItemIds));

@override
String toString() {
  return 'WeekFocus(userId: $userId, weekStart: $weekStart, focusItemIds: $focusItemIds)';
}


}

/// @nodoc
abstract mixin class $WeekFocusCopyWith<$Res>  {
  factory $WeekFocusCopyWith(WeekFocus value, $Res Function(WeekFocus) _then) = _$WeekFocusCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, List<String> focusItemIds
});




}
/// @nodoc
class _$WeekFocusCopyWithImpl<$Res>
    implements $WeekFocusCopyWith<$Res> {
  _$WeekFocusCopyWithImpl(this._self, this._then);

  final WeekFocus _self;
  final $Res Function(WeekFocus) _then;

/// Create a copy of WeekFocus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? weekStart = null,Object? focusItemIds = null,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,focusItemIds: null == focusItemIds ? _self.focusItemIds : focusItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [WeekFocus].
extension WeekFocusPatterns on WeekFocus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WeekFocus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WeekFocus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WeekFocus value)  $default,){
final _that = this;
switch (_that) {
case _WeekFocus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WeekFocus value)?  $default,){
final _that = this;
switch (_that) {
case _WeekFocus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  List<String> focusItemIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WeekFocus() when $default != null:
return $default(_that.userId,_that.weekStart,_that.focusItemIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  List<String> focusItemIds)  $default,) {final _that = this;
switch (_that) {
case _WeekFocus():
return $default(_that.userId,_that.weekStart,_that.focusItemIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime weekStart,  List<String> focusItemIds)?  $default,) {final _that = this;
switch (_that) {
case _WeekFocus() when $default != null:
return $default(_that.userId,_that.weekStart,_that.focusItemIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WeekFocus implements WeekFocus {
  const _WeekFocus({required this.userId, @DateOnlyConverter() required this.weekStart, this.focusItemIds = const <String>[]});
  factory _WeekFocus.fromJson(Map<String, dynamic> json) => _$WeekFocusFromJson(json);

@override final  String userId;
@override@DateOnlyConverter() final  DateTime weekStart;
/// `roadmap_items.id`, in the order picked.
@override@JsonKey() final  List<String> focusItemIds;

/// Create a copy of WeekFocus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeekFocusCopyWith<_WeekFocus> get copyWith => __$WeekFocusCopyWithImpl<_WeekFocus>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeekFocusToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeekFocus&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&const DeepCollectionEquality().equals(other.focusItemIds, focusItemIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,const DeepCollectionEquality().hash(focusItemIds));

@override
String toString() {
  return 'WeekFocus(userId: $userId, weekStart: $weekStart, focusItemIds: $focusItemIds)';
}


}

/// @nodoc
abstract mixin class _$WeekFocusCopyWith<$Res> implements $WeekFocusCopyWith<$Res> {
  factory _$WeekFocusCopyWith(_WeekFocus value, $Res Function(_WeekFocus) _then) = __$WeekFocusCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, List<String> focusItemIds
});




}
/// @nodoc
class __$WeekFocusCopyWithImpl<$Res>
    implements _$WeekFocusCopyWith<$Res> {
  __$WeekFocusCopyWithImpl(this._self, this._then);

  final _WeekFocus _self;
  final $Res Function(_WeekFocus) _then;

/// Create a copy of WeekFocus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? weekStart = null,Object? focusItemIds = null,}) {
  return _then(_WeekFocus(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,focusItemIds: null == focusItemIds ? _self.focusItemIds : focusItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
