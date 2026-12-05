// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'weekly_log_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AreaCounterEntry {

 String get userId;/// Sunday of the program week.
@DateOnlyConverter() DateTime get weekStart; String get areaId;/// Counter key -> number. A missing key = not answered (not zero).
 Map<String, num> get counts;/// "إيه اللي نفع؟", one line.
 String? get note;
/// Create a copy of AreaCounterEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AreaCounterEntryCopyWith<AreaCounterEntry> get copyWith => _$AreaCounterEntryCopyWithImpl<AreaCounterEntry>(this as AreaCounterEntry, _$identity);

  /// Serializes this AreaCounterEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AreaCounterEntry&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&const DeepCollectionEquality().equals(other.counts, counts)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,areaId,const DeepCollectionEquality().hash(counts),note);

@override
String toString() {
  return 'AreaCounterEntry(userId: $userId, weekStart: $weekStart, areaId: $areaId, counts: $counts, note: $note)';
}


}

/// @nodoc
abstract mixin class $AreaCounterEntryCopyWith<$Res>  {
  factory $AreaCounterEntryCopyWith(AreaCounterEntry value, $Res Function(AreaCounterEntry) _then) = _$AreaCounterEntryCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, String areaId, Map<String, num> counts, String? note
});




}
/// @nodoc
class _$AreaCounterEntryCopyWithImpl<$Res>
    implements $AreaCounterEntryCopyWith<$Res> {
  _$AreaCounterEntryCopyWithImpl(this._self, this._then);

  final AreaCounterEntry _self;
  final $Res Function(AreaCounterEntry) _then;

/// Create a copy of AreaCounterEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? weekStart = null,Object? areaId = null,Object? counts = null,Object? note = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,areaId: null == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as String,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as Map<String, num>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AreaCounterEntry].
extension AreaCounterEntryPatterns on AreaCounterEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AreaCounterEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AreaCounterEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AreaCounterEntry value)  $default,){
final _that = this;
switch (_that) {
case _AreaCounterEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AreaCounterEntry value)?  $default,){
final _that = this;
switch (_that) {
case _AreaCounterEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String areaId,  Map<String, num> counts,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AreaCounterEntry() when $default != null:
return $default(_that.userId,_that.weekStart,_that.areaId,_that.counts,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String areaId,  Map<String, num> counts,  String? note)  $default,) {final _that = this;
switch (_that) {
case _AreaCounterEntry():
return $default(_that.userId,_that.weekStart,_that.areaId,_that.counts,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime weekStart,  String areaId,  Map<String, num> counts,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _AreaCounterEntry() when $default != null:
return $default(_that.userId,_that.weekStart,_that.areaId,_that.counts,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AreaCounterEntry extends AreaCounterEntry {
  const _AreaCounterEntry({required this.userId, @DateOnlyConverter() required this.weekStart, required this.areaId, this.counts = const <String, num>{}, this.note}): super._();
  factory _AreaCounterEntry.fromJson(Map<String, dynamic> json) => _$AreaCounterEntryFromJson(json);

@override final  String userId;
/// Sunday of the program week.
@override@DateOnlyConverter() final  DateTime weekStart;
@override final  String areaId;
/// Counter key -> number. A missing key = not answered (not zero).
@override@JsonKey() final  Map<String, num> counts;
/// "إيه اللي نفع؟", one line.
@override final  String? note;

/// Create a copy of AreaCounterEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AreaCounterEntryCopyWith<_AreaCounterEntry> get copyWith => __$AreaCounterEntryCopyWithImpl<_AreaCounterEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AreaCounterEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AreaCounterEntry&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&const DeepCollectionEquality().equals(other.counts, counts)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,weekStart,areaId,const DeepCollectionEquality().hash(counts),note);

@override
String toString() {
  return 'AreaCounterEntry(userId: $userId, weekStart: $weekStart, areaId: $areaId, counts: $counts, note: $note)';
}


}

/// @nodoc
abstract mixin class _$AreaCounterEntryCopyWith<$Res> implements $AreaCounterEntryCopyWith<$Res> {
  factory _$AreaCounterEntryCopyWith(_AreaCounterEntry value, $Res Function(_AreaCounterEntry) _then) = __$AreaCounterEntryCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime weekStart, String areaId, Map<String, num> counts, String? note
});




}
/// @nodoc
class __$AreaCounterEntryCopyWithImpl<$Res>
    implements _$AreaCounterEntryCopyWith<$Res> {
  __$AreaCounterEntryCopyWithImpl(this._self, this._then);

  final _AreaCounterEntry _self;
  final $Res Function(_AreaCounterEntry) _then;

/// Create a copy of AreaCounterEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? weekStart = null,Object? areaId = null,Object? counts = null,Object? note = freezed,}) {
  return _then(_AreaCounterEntry(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,areaId: null == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as String,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as Map<String, num>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$WinEntry {

 String get id; String get userId;@DateOnlyConverter() DateTime get weekStart; String get text;/// 1..3, the order typed in the check-in.
 int get sort;@UtcDateTimeConverter() DateTime get createdAt;
/// Create a copy of WinEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WinEntryCopyWith<WinEntry> get copyWith => _$WinEntryCopyWithImpl<WinEntry>(this as WinEntry, _$identity);

  /// Serializes this WinEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WinEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.text, text) || other.text == text)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,weekStart,text,sort,createdAt);

@override
String toString() {
  return 'WinEntry(id: $id, userId: $userId, weekStart: $weekStart, text: $text, sort: $sort, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $WinEntryCopyWith<$Res>  {
  factory $WinEntryCopyWith(WinEntry value, $Res Function(WinEntry) _then) = _$WinEntryCopyWithImpl;
@useResult
$Res call({
 String id, String userId,@DateOnlyConverter() DateTime weekStart, String text, int sort,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class _$WinEntryCopyWithImpl<$Res>
    implements $WinEntryCopyWith<$Res> {
  _$WinEntryCopyWithImpl(this._self, this._then);

  final WinEntry _self;
  final $Res Function(WinEntry) _then;

/// Create a copy of WinEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? weekStart = null,Object? text = null,Object? sort = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WinEntry].
extension WinEntryPatterns on WinEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WinEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WinEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WinEntry value)  $default,){
final _that = this;
switch (_that) {
case _WinEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WinEntry value)?  $default,){
final _that = this;
switch (_that) {
case _WinEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId, @DateOnlyConverter()  DateTime weekStart,  String text,  int sort, @UtcDateTimeConverter()  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WinEntry() when $default != null:
return $default(_that.id,_that.userId,_that.weekStart,_that.text,_that.sort,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId, @DateOnlyConverter()  DateTime weekStart,  String text,  int sort, @UtcDateTimeConverter()  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _WinEntry():
return $default(_that.id,_that.userId,_that.weekStart,_that.text,_that.sort,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId, @DateOnlyConverter()  DateTime weekStart,  String text,  int sort, @UtcDateTimeConverter()  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _WinEntry() when $default != null:
return $default(_that.id,_that.userId,_that.weekStart,_that.text,_that.sort,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WinEntry implements WinEntry {
  const _WinEntry({required this.id, required this.userId, @DateOnlyConverter() required this.weekStart, required this.text, this.sort = 1, @UtcDateTimeConverter() required this.createdAt});
  factory _WinEntry.fromJson(Map<String, dynamic> json) => _$WinEntryFromJson(json);

@override final  String id;
@override final  String userId;
@override@DateOnlyConverter() final  DateTime weekStart;
@override final  String text;
/// 1..3, the order typed in the check-in.
@override@JsonKey() final  int sort;
@override@UtcDateTimeConverter() final  DateTime createdAt;

/// Create a copy of WinEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WinEntryCopyWith<_WinEntry> get copyWith => __$WinEntryCopyWithImpl<_WinEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WinEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WinEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.text, text) || other.text == text)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,weekStart,text,sort,createdAt);

@override
String toString() {
  return 'WinEntry(id: $id, userId: $userId, weekStart: $weekStart, text: $text, sort: $sort, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$WinEntryCopyWith<$Res> implements $WinEntryCopyWith<$Res> {
  factory _$WinEntryCopyWith(_WinEntry value, $Res Function(_WinEntry) _then) = __$WinEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId,@DateOnlyConverter() DateTime weekStart, String text, int sort,@UtcDateTimeConverter() DateTime createdAt
});




}
/// @nodoc
class __$WinEntryCopyWithImpl<$Res>
    implements _$WinEntryCopyWith<$Res> {
  __$WinEntryCopyWithImpl(this._self, this._then);

  final _WinEntry _self;
  final $Res Function(_WinEntry) _then;

/// Create a copy of WinEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? weekStart = null,Object? text = null,Object? sort = null,Object? createdAt = null,}) {
  return _then(_WinEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$BodyCheckin {

 String get userId;/// First day of the month.
@DateOnlyConverter() DateTime get month; double? get weightKg; double? get waistCm;/// 1..10.
 int? get energy;
/// Create a copy of BodyCheckin
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BodyCheckinCopyWith<BodyCheckin> get copyWith => _$BodyCheckinCopyWithImpl<BodyCheckin>(this as BodyCheckin, _$identity);

  /// Serializes this BodyCheckin to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BodyCheckin&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.month, month) || other.month == month)&&(identical(other.weightKg, weightKg) || other.weightKg == weightKg)&&(identical(other.waistCm, waistCm) || other.waistCm == waistCm)&&(identical(other.energy, energy) || other.energy == energy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,month,weightKg,waistCm,energy);

@override
String toString() {
  return 'BodyCheckin(userId: $userId, month: $month, weightKg: $weightKg, waistCm: $waistCm, energy: $energy)';
}


}

/// @nodoc
abstract mixin class $BodyCheckinCopyWith<$Res>  {
  factory $BodyCheckinCopyWith(BodyCheckin value, $Res Function(BodyCheckin) _then) = _$BodyCheckinCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime month, double? weightKg, double? waistCm, int? energy
});




}
/// @nodoc
class _$BodyCheckinCopyWithImpl<$Res>
    implements $BodyCheckinCopyWith<$Res> {
  _$BodyCheckinCopyWithImpl(this._self, this._then);

  final BodyCheckin _self;
  final $Res Function(BodyCheckin) _then;

/// Create a copy of BodyCheckin
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? month = null,Object? weightKg = freezed,Object? waistCm = freezed,Object? energy = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as DateTime,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,waistCm: freezed == waistCm ? _self.waistCm : waistCm // ignore: cast_nullable_to_non_nullable
as double?,energy: freezed == energy ? _self.energy : energy // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [BodyCheckin].
extension BodyCheckinPatterns on BodyCheckin {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BodyCheckin value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BodyCheckin() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BodyCheckin value)  $default,){
final _that = this;
switch (_that) {
case _BodyCheckin():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BodyCheckin value)?  $default,){
final _that = this;
switch (_that) {
case _BodyCheckin() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime month,  double? weightKg,  double? waistCm,  int? energy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BodyCheckin() when $default != null:
return $default(_that.userId,_that.month,_that.weightKg,_that.waistCm,_that.energy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime month,  double? weightKg,  double? waistCm,  int? energy)  $default,) {final _that = this;
switch (_that) {
case _BodyCheckin():
return $default(_that.userId,_that.month,_that.weightKg,_that.waistCm,_that.energy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime month,  double? weightKg,  double? waistCm,  int? energy)?  $default,) {final _that = this;
switch (_that) {
case _BodyCheckin() when $default != null:
return $default(_that.userId,_that.month,_that.weightKg,_that.waistCm,_that.energy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BodyCheckin extends BodyCheckin {
  const _BodyCheckin({required this.userId, @DateOnlyConverter() required this.month, this.weightKg, this.waistCm, this.energy}): super._();
  factory _BodyCheckin.fromJson(Map<String, dynamic> json) => _$BodyCheckinFromJson(json);

@override final  String userId;
/// First day of the month.
@override@DateOnlyConverter() final  DateTime month;
@override final  double? weightKg;
@override final  double? waistCm;
/// 1..10.
@override final  int? energy;

/// Create a copy of BodyCheckin
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BodyCheckinCopyWith<_BodyCheckin> get copyWith => __$BodyCheckinCopyWithImpl<_BodyCheckin>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BodyCheckinToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BodyCheckin&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.month, month) || other.month == month)&&(identical(other.weightKg, weightKg) || other.weightKg == weightKg)&&(identical(other.waistCm, waistCm) || other.waistCm == waistCm)&&(identical(other.energy, energy) || other.energy == energy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,month,weightKg,waistCm,energy);

@override
String toString() {
  return 'BodyCheckin(userId: $userId, month: $month, weightKg: $weightKg, waistCm: $waistCm, energy: $energy)';
}


}

/// @nodoc
abstract mixin class _$BodyCheckinCopyWith<$Res> implements $BodyCheckinCopyWith<$Res> {
  factory _$BodyCheckinCopyWith(_BodyCheckin value, $Res Function(_BodyCheckin) _then) = __$BodyCheckinCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime month, double? weightKg, double? waistCm, int? energy
});




}
/// @nodoc
class __$BodyCheckinCopyWithImpl<$Res>
    implements _$BodyCheckinCopyWith<$Res> {
  __$BodyCheckinCopyWithImpl(this._self, this._then);

  final _BodyCheckin _self;
  final $Res Function(_BodyCheckin) _then;

/// Create a copy of BodyCheckin
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? month = null,Object? weightKg = freezed,Object? waistCm = freezed,Object? energy = freezed,}) {
  return _then(_BodyCheckin(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as DateTime,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,waistCm: freezed == waistCm ? _self.waistCm : waistCm // ignore: cast_nullable_to_non_nullable
as double?,energy: freezed == energy ? _self.energy : energy // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
