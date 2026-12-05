// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'weekly_review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WeeklyReview {

 String get userId;@DateOnlyConverter() DateTime get weekStart; String? get summary; String? get wins; String? get nextFocus; String get writtenBy;
/// Create a copy of WeeklyReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeeklyReviewCopyWith<WeeklyReview> get copyWith => _$WeeklyReviewCopyWithImpl<WeeklyReview>(this as WeeklyReview, _$identity);

  /// Serializes this WeeklyReview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeeklyReview&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.wins, wins) || other.wins == wins)&&(identical(other.nextFocus, nextFocus) || other.nextFocus == nextFocus)&&(identical(other.writtenBy, writtenBy) || other.writtenBy == writtenBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,summary,wins,nextFocus,writtenBy);

@override
String toString() {
  return 'WeeklyReview(userId: $userId, weekStart: $weekStart, summary: $summary, wins: $wins, nextFocus: $nextFocus, writtenBy: $writtenBy)';
}


}

/// @nodoc
abstract mixin class $WeeklyReviewCopyWith<$Res>  {
  factory $WeeklyReviewCopyWith(WeeklyReview value, $Res Function(WeeklyReview) _then) = _$WeeklyReviewCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, String? summary, String? wins, String? nextFocus, String writtenBy
});




}
/// @nodoc
class _$WeeklyReviewCopyWithImpl<$Res>
    implements $WeeklyReviewCopyWith<$Res> {
  _$WeeklyReviewCopyWithImpl(this._self, this._then);

  final WeeklyReview _self;
  final $Res Function(WeeklyReview) _then;

/// Create a copy of WeeklyReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? weekStart = null,Object? summary = freezed,Object? wins = freezed,Object? nextFocus = freezed,Object? writtenBy = null,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,wins: freezed == wins ? _self.wins : wins // ignore: cast_nullable_to_non_nullable
as String?,nextFocus: freezed == nextFocus ? _self.nextFocus : nextFocus // ignore: cast_nullable_to_non_nullable
as String?,writtenBy: null == writtenBy ? _self.writtenBy : writtenBy // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [WeeklyReview].
extension WeeklyReviewPatterns on WeeklyReview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WeeklyReview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WeeklyReview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WeeklyReview value)  $default,){
final _that = this;
switch (_that) {
case _WeeklyReview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WeeklyReview value)?  $default,){
final _that = this;
switch (_that) {
case _WeeklyReview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String? summary,  String? wins,  String? nextFocus,  String writtenBy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WeeklyReview() when $default != null:
return $default(_that.userId,_that.weekStart,_that.summary,_that.wins,_that.nextFocus,_that.writtenBy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String? summary,  String? wins,  String? nextFocus,  String writtenBy)  $default,) {final _that = this;
switch (_that) {
case _WeeklyReview():
return $default(_that.userId,_that.weekStart,_that.summary,_that.wins,_that.nextFocus,_that.writtenBy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String? summary,  String? wins,  String? nextFocus,  String writtenBy)?  $default,) {final _that = this;
switch (_that) {
case _WeeklyReview() when $default != null:
return $default(_that.userId,_that.weekStart,_that.summary,_that.wins,_that.nextFocus,_that.writtenBy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WeeklyReview implements WeeklyReview {
  const _WeeklyReview({required this.userId, @DateOnlyConverter() required this.weekStart, this.summary, this.wins, this.nextFocus, this.writtenBy = 'claude'});
  factory _WeeklyReview.fromJson(Map<String, dynamic> json) => _$WeeklyReviewFromJson(json);

@override final  String userId;
@override@DateOnlyConverter() final  DateTime weekStart;
@override final  String? summary;
@override final  String? wins;
@override final  String? nextFocus;
@override@JsonKey() final  String writtenBy;

/// Create a copy of WeeklyReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeeklyReviewCopyWith<_WeeklyReview> get copyWith => __$WeeklyReviewCopyWithImpl<_WeeklyReview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeeklyReviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeeklyReview&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.wins, wins) || other.wins == wins)&&(identical(other.nextFocus, nextFocus) || other.nextFocus == nextFocus)&&(identical(other.writtenBy, writtenBy) || other.writtenBy == writtenBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,summary,wins,nextFocus,writtenBy);

@override
String toString() {
  return 'WeeklyReview(userId: $userId, weekStart: $weekStart, summary: $summary, wins: $wins, nextFocus: $nextFocus, writtenBy: $writtenBy)';
}


}

/// @nodoc
abstract mixin class _$WeeklyReviewCopyWith<$Res> implements $WeeklyReviewCopyWith<$Res> {
  factory _$WeeklyReviewCopyWith(_WeeklyReview value, $Res Function(_WeeklyReview) _then) = __$WeeklyReviewCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, String? summary, String? wins, String? nextFocus, String writtenBy
});




}
/// @nodoc
class __$WeeklyReviewCopyWithImpl<$Res>
    implements _$WeeklyReviewCopyWith<$Res> {
  __$WeeklyReviewCopyWithImpl(this._self, this._then);

  final _WeeklyReview _self;
  final $Res Function(_WeeklyReview) _then;

/// Create a copy of WeeklyReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? weekStart = null,Object? summary = freezed,Object? wins = freezed,Object? nextFocus = freezed,Object? writtenBy = null,}) {
  return _then(_WeeklyReview(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,wins: freezed == wins ? _self.wins : wins // ignore: cast_nullable_to_non_nullable
as String?,nextFocus: freezed == nextFocus ? _self.nextFocus : nextFocus // ignore: cast_nullable_to_non_nullable
as String?,writtenBy: null == writtenBy ? _self.writtenBy : writtenBy // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
