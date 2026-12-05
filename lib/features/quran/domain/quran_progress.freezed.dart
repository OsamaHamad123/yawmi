// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quran_progress.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuranProgress {

 String get userId;/// Local date the current khatma began.
@DateOnlyConverter() DateTime get khatmaStarted;/// The page he is on now (next to read), 1..604.
 int get currentPage;/// Completed khatmas since tracking started.
 int get khatmasDone;
/// Create a copy of QuranProgress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuranProgressCopyWith<QuranProgress> get copyWith => _$QuranProgressCopyWithImpl<QuranProgress>(this as QuranProgress, _$identity);

  /// Serializes this QuranProgress to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuranProgress&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.khatmaStarted, khatmaStarted) || other.khatmaStarted == khatmaStarted)&&(identical(other.currentPage, currentPage) || other.currentPage == currentPage)&&(identical(other.khatmasDone, khatmasDone) || other.khatmasDone == khatmasDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,khatmaStarted,currentPage,khatmasDone);

@override
String toString() {
  return 'QuranProgress(userId: $userId, khatmaStarted: $khatmaStarted, currentPage: $currentPage, khatmasDone: $khatmasDone)';
}


}

/// @nodoc
abstract mixin class $QuranProgressCopyWith<$Res>  {
  factory $QuranProgressCopyWith(QuranProgress value, $Res Function(QuranProgress) _then) = _$QuranProgressCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime khatmaStarted, int currentPage, int khatmasDone
});




}
/// @nodoc
class _$QuranProgressCopyWithImpl<$Res>
    implements $QuranProgressCopyWith<$Res> {
  _$QuranProgressCopyWithImpl(this._self, this._then);

  final QuranProgress _self;
  final $Res Function(QuranProgress) _then;

/// Create a copy of QuranProgress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? khatmaStarted = null,Object? currentPage = null,Object? khatmasDone = null,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,khatmaStarted: null == khatmaStarted ? _self.khatmaStarted : khatmaStarted // ignore: cast_nullable_to_non_nullable
as DateTime,currentPage: null == currentPage ? _self.currentPage : currentPage // ignore: cast_nullable_to_non_nullable
as int,khatmasDone: null == khatmasDone ? _self.khatmasDone : khatmasDone // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [QuranProgress].
extension QuranProgressPatterns on QuranProgress {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuranProgress value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuranProgress() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuranProgress value)  $default,){
final _that = this;
switch (_that) {
case _QuranProgress():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuranProgress value)?  $default,){
final _that = this;
switch (_that) {
case _QuranProgress() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime khatmaStarted,  int currentPage,  int khatmasDone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuranProgress() when $default != null:
return $default(_that.userId,_that.khatmaStarted,_that.currentPage,_that.khatmasDone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime khatmaStarted,  int currentPage,  int khatmasDone)  $default,) {final _that = this;
switch (_that) {
case _QuranProgress():
return $default(_that.userId,_that.khatmaStarted,_that.currentPage,_that.khatmasDone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime khatmaStarted,  int currentPage,  int khatmasDone)?  $default,) {final _that = this;
switch (_that) {
case _QuranProgress() when $default != null:
return $default(_that.userId,_that.khatmaStarted,_that.currentPage,_that.khatmasDone);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuranProgress implements QuranProgress {
  const _QuranProgress({required this.userId, @DateOnlyConverter() required this.khatmaStarted, this.currentPage = 1, this.khatmasDone = 0});
  factory _QuranProgress.fromJson(Map<String, dynamic> json) => _$QuranProgressFromJson(json);

@override final  String userId;
/// Local date the current khatma began.
@override@DateOnlyConverter() final  DateTime khatmaStarted;
/// The page he is on now (next to read), 1..604.
@override@JsonKey() final  int currentPage;
/// Completed khatmas since tracking started.
@override@JsonKey() final  int khatmasDone;

/// Create a copy of QuranProgress
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuranProgressCopyWith<_QuranProgress> get copyWith => __$QuranProgressCopyWithImpl<_QuranProgress>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuranProgressToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuranProgress&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.khatmaStarted, khatmaStarted) || other.khatmaStarted == khatmaStarted)&&(identical(other.currentPage, currentPage) || other.currentPage == currentPage)&&(identical(other.khatmasDone, khatmasDone) || other.khatmasDone == khatmasDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,khatmaStarted,currentPage,khatmasDone);

@override
String toString() {
  return 'QuranProgress(userId: $userId, khatmaStarted: $khatmaStarted, currentPage: $currentPage, khatmasDone: $khatmasDone)';
}


}

/// @nodoc
abstract mixin class _$QuranProgressCopyWith<$Res> implements $QuranProgressCopyWith<$Res> {
  factory _$QuranProgressCopyWith(_QuranProgress value, $Res Function(_QuranProgress) _then) = __$QuranProgressCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime khatmaStarted, int currentPage, int khatmasDone
});




}
/// @nodoc
class __$QuranProgressCopyWithImpl<$Res>
    implements _$QuranProgressCopyWith<$Res> {
  __$QuranProgressCopyWithImpl(this._self, this._then);

  final _QuranProgress _self;
  final $Res Function(_QuranProgress) _then;

/// Create a copy of QuranProgress
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? khatmaStarted = null,Object? currentPage = null,Object? khatmasDone = null,}) {
  return _then(_QuranProgress(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,khatmaStarted: null == khatmaStarted ? _self.khatmaStarted : khatmaStarted // ignore: cast_nullable_to_non_nullable
as DateTime,currentPage: null == currentPage ? _self.currentPage : currentPage // ignore: cast_nullable_to_non_nullable
as int,khatmasDone: null == khatmasDone ? _self.khatmasDone : khatmasDone // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
