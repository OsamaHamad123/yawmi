// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'monthly_review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MonthlyReview {

 String get userId;/// First day of the month.
@DateOnlyConverter() DateTime get month;/// `areas.id` -> 1..10, for the areas active that month. A missing key
/// = not rated (not zero).
 Map<String, int> get ratings;/// «أهم حاجة نجحت», at most [maxText] characters.
 String? get best;/// «تعديل واحد», at most [maxText] characters.
 String? get oneChange;
/// Create a copy of MonthlyReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MonthlyReviewCopyWith<MonthlyReview> get copyWith => _$MonthlyReviewCopyWithImpl<MonthlyReview>(this as MonthlyReview, _$identity);

  /// Serializes this MonthlyReview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MonthlyReview&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.month, month) || other.month == month)&&const DeepCollectionEquality().equals(other.ratings, ratings)&&(identical(other.best, best) || other.best == best)&&(identical(other.oneChange, oneChange) || other.oneChange == oneChange));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,month,const DeepCollectionEquality().hash(ratings),best,oneChange);

@override
String toString() {
  return 'MonthlyReview(userId: $userId, month: $month, ratings: $ratings, best: $best, oneChange: $oneChange)';
}


}

/// @nodoc
abstract mixin class $MonthlyReviewCopyWith<$Res>  {
  factory $MonthlyReviewCopyWith(MonthlyReview value, $Res Function(MonthlyReview) _then) = _$MonthlyReviewCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime month, Map<String, int> ratings, String? best, String? oneChange
});




}
/// @nodoc
class _$MonthlyReviewCopyWithImpl<$Res>
    implements $MonthlyReviewCopyWith<$Res> {
  _$MonthlyReviewCopyWithImpl(this._self, this._then);

  final MonthlyReview _self;
  final $Res Function(MonthlyReview) _then;

/// Create a copy of MonthlyReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? month = null,Object? ratings = null,Object? best = freezed,Object? oneChange = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as DateTime,ratings: null == ratings ? _self.ratings : ratings // ignore: cast_nullable_to_non_nullable
as Map<String, int>,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as String?,oneChange: freezed == oneChange ? _self.oneChange : oneChange // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MonthlyReview].
extension MonthlyReviewPatterns on MonthlyReview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MonthlyReview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MonthlyReview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MonthlyReview value)  $default,){
final _that = this;
switch (_that) {
case _MonthlyReview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MonthlyReview value)?  $default,){
final _that = this;
switch (_that) {
case _MonthlyReview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime month,  Map<String, int> ratings,  String? best,  String? oneChange)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MonthlyReview() when $default != null:
return $default(_that.userId,_that.month,_that.ratings,_that.best,_that.oneChange);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime month,  Map<String, int> ratings,  String? best,  String? oneChange)  $default,) {final _that = this;
switch (_that) {
case _MonthlyReview():
return $default(_that.userId,_that.month,_that.ratings,_that.best,_that.oneChange);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime month,  Map<String, int> ratings,  String? best,  String? oneChange)?  $default,) {final _that = this;
switch (_that) {
case _MonthlyReview() when $default != null:
return $default(_that.userId,_that.month,_that.ratings,_that.best,_that.oneChange);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MonthlyReview extends MonthlyReview {
  const _MonthlyReview({required this.userId, @DateOnlyConverter() required this.month, this.ratings = const <String, int>{}, this.best, this.oneChange}): super._();
  factory _MonthlyReview.fromJson(Map<String, dynamic> json) => _$MonthlyReviewFromJson(json);

@override final  String userId;
/// First day of the month.
@override@DateOnlyConverter() final  DateTime month;
/// `areas.id` -> 1..10, for the areas active that month. A missing key
/// = not rated (not zero).
@override@JsonKey() final  Map<String, int> ratings;
/// «أهم حاجة نجحت», at most [maxText] characters.
@override final  String? best;
/// «تعديل واحد», at most [maxText] characters.
@override final  String? oneChange;

/// Create a copy of MonthlyReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MonthlyReviewCopyWith<_MonthlyReview> get copyWith => __$MonthlyReviewCopyWithImpl<_MonthlyReview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MonthlyReviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MonthlyReview&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.month, month) || other.month == month)&&const DeepCollectionEquality().equals(other.ratings, ratings)&&(identical(other.best, best) || other.best == best)&&(identical(other.oneChange, oneChange) || other.oneChange == oneChange));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,month,const DeepCollectionEquality().hash(ratings),best,oneChange);

@override
String toString() {
  return 'MonthlyReview(userId: $userId, month: $month, ratings: $ratings, best: $best, oneChange: $oneChange)';
}


}

/// @nodoc
abstract mixin class _$MonthlyReviewCopyWith<$Res> implements $MonthlyReviewCopyWith<$Res> {
  factory _$MonthlyReviewCopyWith(_MonthlyReview value, $Res Function(_MonthlyReview) _then) = __$MonthlyReviewCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime month, Map<String, int> ratings, String? best, String? oneChange
});




}
/// @nodoc
class __$MonthlyReviewCopyWithImpl<$Res>
    implements _$MonthlyReviewCopyWith<$Res> {
  __$MonthlyReviewCopyWithImpl(this._self, this._then);

  final _MonthlyReview _self;
  final $Res Function(_MonthlyReview) _then;

/// Create a copy of MonthlyReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? month = null,Object? ratings = null,Object? best = freezed,Object? oneChange = freezed,}) {
  return _then(_MonthlyReview(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as DateTime,ratings: null == ratings ? _self.ratings : ratings // ignore: cast_nullable_to_non_nullable
as Map<String, int>,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as String?,oneChange: freezed == oneChange ? _self.oneChange : oneChange // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
