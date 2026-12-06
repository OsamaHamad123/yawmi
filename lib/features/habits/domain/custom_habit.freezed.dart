// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'custom_habit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CustomHabit {

 String get id; String get userId;/// What the tile says ("أذكار الصباح"), <= [maxTitleLength].
 String get title; int get sort;/// Hidden from Today / Settings, history kept (doesn't count against
/// [maxActive]).
 bool get archived;@UtcDateTimeConverter() DateTime get createdAt;/// Days the habit is due, bit = [weekdayBit] (Sunday 1 .. Saturday 64,
/// like Postgres `extract(dow)`). [everyDay] by default. A day outside
/// the mask is hidden on Today and never counts as missed.
 int get weekdays;/// Null = yes/no. Else a count habit, done on a day once its
/// [HabitCheck.count] reaches it.
 int? get target;
/// Create a copy of CustomHabit
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomHabitCopyWith<CustomHabit> get copyWith => _$CustomHabitCopyWithImpl<CustomHabit>(this as CustomHabit, _$identity);

  /// Serializes this CustomHabit to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomHabit&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.title, title) || other.title == title)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.archived, archived) || other.archived == archived)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.weekdays, weekdays) || other.weekdays == weekdays)&&(identical(other.target, target) || other.target == target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,title,sort,archived,createdAt,weekdays,target);

@override
String toString() {
  return 'CustomHabit(id: $id, userId: $userId, title: $title, sort: $sort, archived: $archived, createdAt: $createdAt, weekdays: $weekdays, target: $target)';
}


}

/// @nodoc
abstract mixin class $CustomHabitCopyWith<$Res>  {
  factory $CustomHabitCopyWith(CustomHabit value, $Res Function(CustomHabit) _then) = _$CustomHabitCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String title, int sort, bool archived,@UtcDateTimeConverter() DateTime createdAt, int weekdays, int? target
});




}
/// @nodoc
class _$CustomHabitCopyWithImpl<$Res>
    implements $CustomHabitCopyWith<$Res> {
  _$CustomHabitCopyWithImpl(this._self, this._then);

  final CustomHabit _self;
  final $Res Function(CustomHabit) _then;

/// Create a copy of CustomHabit
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? sort = null,Object? archived = null,Object? createdAt = null,Object? weekdays = null,Object? target = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,archived: null == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,weekdays: null == weekdays ? _self.weekdays : weekdays // ignore: cast_nullable_to_non_nullable
as int,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [CustomHabit].
extension CustomHabitPatterns on CustomHabit {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CustomHabit value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CustomHabit() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CustomHabit value)  $default,){
final _that = this;
switch (_that) {
case _CustomHabit():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CustomHabit value)?  $default,){
final _that = this;
switch (_that) {
case _CustomHabit() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String title,  int sort,  bool archived, @UtcDateTimeConverter()  DateTime createdAt,  int weekdays,  int? target)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CustomHabit() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.sort,_that.archived,_that.createdAt,_that.weekdays,_that.target);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String title,  int sort,  bool archived, @UtcDateTimeConverter()  DateTime createdAt,  int weekdays,  int? target)  $default,) {final _that = this;
switch (_that) {
case _CustomHabit():
return $default(_that.id,_that.userId,_that.title,_that.sort,_that.archived,_that.createdAt,_that.weekdays,_that.target);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String title,  int sort,  bool archived, @UtcDateTimeConverter()  DateTime createdAt,  int weekdays,  int? target)?  $default,) {final _that = this;
switch (_that) {
case _CustomHabit() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.sort,_that.archived,_that.createdAt,_that.weekdays,_that.target);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CustomHabit extends CustomHabit {
  const _CustomHabit({required this.id, required this.userId, required this.title, this.sort = 0, this.archived = false, @UtcDateTimeConverter() required this.createdAt, this.weekdays = CustomHabit.everyDay, this.target}): super._();
  factory _CustomHabit.fromJson(Map<String, dynamic> json) => _$CustomHabitFromJson(json);

@override final  String id;
@override final  String userId;
/// What the tile says ("أذكار الصباح"), <= [maxTitleLength].
@override final  String title;
@override@JsonKey() final  int sort;
/// Hidden from Today / Settings, history kept (doesn't count against
/// [maxActive]).
@override@JsonKey() final  bool archived;
@override@UtcDateTimeConverter() final  DateTime createdAt;
/// Days the habit is due, bit = [weekdayBit] (Sunday 1 .. Saturday 64,
/// like Postgres `extract(dow)`). [everyDay] by default. A day outside
/// the mask is hidden on Today and never counts as missed.
@override@JsonKey() final  int weekdays;
/// Null = yes/no. Else a count habit, done on a day once its
/// [HabitCheck.count] reaches it.
@override final  int? target;

/// Create a copy of CustomHabit
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CustomHabitCopyWith<_CustomHabit> get copyWith => __$CustomHabitCopyWithImpl<_CustomHabit>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CustomHabitToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CustomHabit&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.title, title) || other.title == title)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.archived, archived) || other.archived == archived)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.weekdays, weekdays) || other.weekdays == weekdays)&&(identical(other.target, target) || other.target == target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,title,sort,archived,createdAt,weekdays,target);

@override
String toString() {
  return 'CustomHabit(id: $id, userId: $userId, title: $title, sort: $sort, archived: $archived, createdAt: $createdAt, weekdays: $weekdays, target: $target)';
}


}

/// @nodoc
abstract mixin class _$CustomHabitCopyWith<$Res> implements $CustomHabitCopyWith<$Res> {
  factory _$CustomHabitCopyWith(_CustomHabit value, $Res Function(_CustomHabit) _then) = __$CustomHabitCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String title, int sort, bool archived,@UtcDateTimeConverter() DateTime createdAt, int weekdays, int? target
});




}
/// @nodoc
class __$CustomHabitCopyWithImpl<$Res>
    implements _$CustomHabitCopyWith<$Res> {
  __$CustomHabitCopyWithImpl(this._self, this._then);

  final _CustomHabit _self;
  final $Res Function(_CustomHabit) _then;

/// Create a copy of CustomHabit
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? sort = null,Object? archived = null,Object? createdAt = null,Object? weekdays = null,Object? target = freezed,}) {
  return _then(_CustomHabit(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,archived: null == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,weekdays: null == weekdays ? _self.weekdays : weekdays // ignore: cast_nullable_to_non_nullable
as int,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$HabitCheck {

 String get userId; String get habitId;@DateOnlyConverter() DateTime get date; int? get count;
/// Create a copy of HabitCheck
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HabitCheckCopyWith<HabitCheck> get copyWith => _$HabitCheckCopyWithImpl<HabitCheck>(this as HabitCheck, _$identity);

  /// Serializes this HabitCheck to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HabitCheck&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.habitId, habitId) || other.habitId == habitId)&&(identical(other.date, date) || other.date == date)&&(identical(other.count, count) || other.count == count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,habitId,date,count);

@override
String toString() {
  return 'HabitCheck(userId: $userId, habitId: $habitId, date: $date, count: $count)';
}


}

/// @nodoc
abstract mixin class $HabitCheckCopyWith<$Res>  {
  factory $HabitCheckCopyWith(HabitCheck value, $Res Function(HabitCheck) _then) = _$HabitCheckCopyWithImpl;
@useResult
$Res call({
 String userId, String habitId,@DateOnlyConverter() DateTime date, int? count
});




}
/// @nodoc
class _$HabitCheckCopyWithImpl<$Res>
    implements $HabitCheckCopyWith<$Res> {
  _$HabitCheckCopyWithImpl(this._self, this._then);

  final HabitCheck _self;
  final $Res Function(HabitCheck) _then;

/// Create a copy of HabitCheck
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? habitId = null,Object? date = null,Object? count = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,habitId: null == habitId ? _self.habitId : habitId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,count: freezed == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [HabitCheck].
extension HabitCheckPatterns on HabitCheck {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HabitCheck value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HabitCheck() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HabitCheck value)  $default,){
final _that = this;
switch (_that) {
case _HabitCheck():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HabitCheck value)?  $default,){
final _that = this;
switch (_that) {
case _HabitCheck() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId,  String habitId, @DateOnlyConverter()  DateTime date,  int? count)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HabitCheck() when $default != null:
return $default(_that.userId,_that.habitId,_that.date,_that.count);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId,  String habitId, @DateOnlyConverter()  DateTime date,  int? count)  $default,) {final _that = this;
switch (_that) {
case _HabitCheck():
return $default(_that.userId,_that.habitId,_that.date,_that.count);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId,  String habitId, @DateOnlyConverter()  DateTime date,  int? count)?  $default,) {final _that = this;
switch (_that) {
case _HabitCheck() when $default != null:
return $default(_that.userId,_that.habitId,_that.date,_that.count);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HabitCheck extends HabitCheck {
  const _HabitCheck({required this.userId, required this.habitId, @DateOnlyConverter() required this.date, this.count}): super._();
  factory _HabitCheck.fromJson(Map<String, dynamic> json) => _$HabitCheckFromJson(json);

@override final  String userId;
@override final  String habitId;
@override@DateOnlyConverter() final  DateTime date;
@override final  int? count;

/// Create a copy of HabitCheck
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HabitCheckCopyWith<_HabitCheck> get copyWith => __$HabitCheckCopyWithImpl<_HabitCheck>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HabitCheckToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HabitCheck&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.habitId, habitId) || other.habitId == habitId)&&(identical(other.date, date) || other.date == date)&&(identical(other.count, count) || other.count == count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,habitId,date,count);

@override
String toString() {
  return 'HabitCheck(userId: $userId, habitId: $habitId, date: $date, count: $count)';
}


}

/// @nodoc
abstract mixin class _$HabitCheckCopyWith<$Res> implements $HabitCheckCopyWith<$Res> {
  factory _$HabitCheckCopyWith(_HabitCheck value, $Res Function(_HabitCheck) _then) = __$HabitCheckCopyWithImpl;
@override @useResult
$Res call({
 String userId, String habitId,@DateOnlyConverter() DateTime date, int? count
});




}
/// @nodoc
class __$HabitCheckCopyWithImpl<$Res>
    implements _$HabitCheckCopyWith<$Res> {
  __$HabitCheckCopyWithImpl(this._self, this._then);

  final _HabitCheck _self;
  final $Res Function(_HabitCheck) _then;

/// Create a copy of HabitCheck
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? habitId = null,Object? date = null,Object? count = freezed,}) {
  return _then(_HabitCheck(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,habitId: null == habitId ? _self.habitId : habitId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,count: freezed == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
