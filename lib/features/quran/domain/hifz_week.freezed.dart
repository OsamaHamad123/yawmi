// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hifz_week.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HifzWeek {

 String get userId;/// The Sunday the program week starts on.
@DateOnlyConverter() DateTime get weekStart;/// 1..114, mushaf order (see [Surahs]).
 int get surah;/// New lines memorised this week (0 on a review week).
 int get newLines; bool get reviewWeek; String? get note;
/// Create a copy of HifzWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HifzWeekCopyWith<HifzWeek> get copyWith => _$HifzWeekCopyWithImpl<HifzWeek>(this as HifzWeek, _$identity);

  /// Serializes this HifzWeek to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HifzWeek&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.surah, surah) || other.surah == surah)&&(identical(other.newLines, newLines) || other.newLines == newLines)&&(identical(other.reviewWeek, reviewWeek) || other.reviewWeek == reviewWeek)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,surah,newLines,reviewWeek,note);

@override
String toString() {
  return 'HifzWeek(userId: $userId, weekStart: $weekStart, surah: $surah, newLines: $newLines, reviewWeek: $reviewWeek, note: $note)';
}


}

/// @nodoc
abstract mixin class $HifzWeekCopyWith<$Res>  {
  factory $HifzWeekCopyWith(HifzWeek value, $Res Function(HifzWeek) _then) = _$HifzWeekCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, int surah, int newLines, bool reviewWeek, String? note
});




}
/// @nodoc
class _$HifzWeekCopyWithImpl<$Res>
    implements $HifzWeekCopyWith<$Res> {
  _$HifzWeekCopyWithImpl(this._self, this._then);

  final HifzWeek _self;
  final $Res Function(HifzWeek) _then;

/// Create a copy of HifzWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? weekStart = null,Object? surah = null,Object? newLines = null,Object? reviewWeek = null,Object? note = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,surah: null == surah ? _self.surah : surah // ignore: cast_nullable_to_non_nullable
as int,newLines: null == newLines ? _self.newLines : newLines // ignore: cast_nullable_to_non_nullable
as int,reviewWeek: null == reviewWeek ? _self.reviewWeek : reviewWeek // ignore: cast_nullable_to_non_nullable
as bool,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HifzWeek].
extension HifzWeekPatterns on HifzWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HifzWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HifzWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HifzWeek value)  $default,){
final _that = this;
switch (_that) {
case _HifzWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HifzWeek value)?  $default,){
final _that = this;
switch (_that) {
case _HifzWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  int surah,  int newLines,  bool reviewWeek,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HifzWeek() when $default != null:
return $default(_that.userId,_that.weekStart,_that.surah,_that.newLines,_that.reviewWeek,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  int surah,  int newLines,  bool reviewWeek,  String? note)  $default,) {final _that = this;
switch (_that) {
case _HifzWeek():
return $default(_that.userId,_that.weekStart,_that.surah,_that.newLines,_that.reviewWeek,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime weekStart,  int surah,  int newLines,  bool reviewWeek,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _HifzWeek() when $default != null:
return $default(_that.userId,_that.weekStart,_that.surah,_that.newLines,_that.reviewWeek,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HifzWeek implements HifzWeek {
  const _HifzWeek({required this.userId, @DateOnlyConverter() required this.weekStart, required this.surah, this.newLines = 0, this.reviewWeek = false, this.note});
  factory _HifzWeek.fromJson(Map<String, dynamic> json) => _$HifzWeekFromJson(json);

@override final  String userId;
/// The Sunday the program week starts on.
@override@DateOnlyConverter() final  DateTime weekStart;
/// 1..114, mushaf order (see [Surahs]).
@override final  int surah;
/// New lines memorised this week (0 on a review week).
@override@JsonKey() final  int newLines;
@override@JsonKey() final  bool reviewWeek;
@override final  String? note;

/// Create a copy of HifzWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HifzWeekCopyWith<_HifzWeek> get copyWith => __$HifzWeekCopyWithImpl<_HifzWeek>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HifzWeekToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HifzWeek&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.surah, surah) || other.surah == surah)&&(identical(other.newLines, newLines) || other.newLines == newLines)&&(identical(other.reviewWeek, reviewWeek) || other.reviewWeek == reviewWeek)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,surah,newLines,reviewWeek,note);

@override
String toString() {
  return 'HifzWeek(userId: $userId, weekStart: $weekStart, surah: $surah, newLines: $newLines, reviewWeek: $reviewWeek, note: $note)';
}


}

/// @nodoc
abstract mixin class _$HifzWeekCopyWith<$Res> implements $HifzWeekCopyWith<$Res> {
  factory _$HifzWeekCopyWith(_HifzWeek value, $Res Function(_HifzWeek) _then) = __$HifzWeekCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, int surah, int newLines, bool reviewWeek, String? note
});




}
/// @nodoc
class __$HifzWeekCopyWithImpl<$Res>
    implements _$HifzWeekCopyWith<$Res> {
  __$HifzWeekCopyWithImpl(this._self, this._then);

  final _HifzWeek _self;
  final $Res Function(_HifzWeek) _then;

/// Create a copy of HifzWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? weekStart = null,Object? surah = null,Object? newLines = null,Object? reviewWeek = null,Object? note = freezed,}) {
  return _then(_HifzWeek(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,surah: null == surah ? _self.surah : surah // ignore: cast_nullable_to_non_nullable
as int,newLines: null == newLines ? _self.newLines : newLines // ignore: cast_nullable_to_non_nullable
as int,reviewWeek: null == reviewWeek ? _self.reviewWeek : reviewWeek // ignore: cast_nullable_to_non_nullable
as bool,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
