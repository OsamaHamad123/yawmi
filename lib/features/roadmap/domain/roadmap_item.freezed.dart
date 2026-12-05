// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'roadmap_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RoadmapItem {

 String get id; String get areaId; RoadmapKind get kind; int? get period; String get title; String? get how; String? get doneCriteria; String? get extra; int get sort;
/// Create a copy of RoadmapItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoadmapItemCopyWith<RoadmapItem> get copyWith => _$RoadmapItemCopyWithImpl<RoadmapItem>(this as RoadmapItem, _$identity);

  /// Serializes this RoadmapItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoadmapItem&&(identical(other.id, id) || other.id == id)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.period, period) || other.period == period)&&(identical(other.title, title) || other.title == title)&&(identical(other.how, how) || other.how == how)&&(identical(other.doneCriteria, doneCriteria) || other.doneCriteria == doneCriteria)&&(identical(other.extra, extra) || other.extra == extra)&&(identical(other.sort, sort) || other.sort == sort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,areaId,kind,period,title,how,doneCriteria,extra,sort);

@override
String toString() {
  return 'RoadmapItem(id: $id, areaId: $areaId, kind: $kind, period: $period, title: $title, how: $how, doneCriteria: $doneCriteria, extra: $extra, sort: $sort)';
}


}

/// @nodoc
abstract mixin class $RoadmapItemCopyWith<$Res>  {
  factory $RoadmapItemCopyWith(RoadmapItem value, $Res Function(RoadmapItem) _then) = _$RoadmapItemCopyWithImpl;
@useResult
$Res call({
 String id, String areaId, RoadmapKind kind, int? period, String title, String? how, String? doneCriteria, String? extra, int sort
});




}
/// @nodoc
class _$RoadmapItemCopyWithImpl<$Res>
    implements $RoadmapItemCopyWith<$Res> {
  _$RoadmapItemCopyWithImpl(this._self, this._then);

  final RoadmapItem _self;
  final $Res Function(RoadmapItem) _then;

/// Create a copy of RoadmapItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? areaId = null,Object? kind = null,Object? period = freezed,Object? title = null,Object? how = freezed,Object? doneCriteria = freezed,Object? extra = freezed,Object? sort = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,areaId: null == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RoadmapKind,period: freezed == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as int?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,how: freezed == how ? _self.how : how // ignore: cast_nullable_to_non_nullable
as String?,doneCriteria: freezed == doneCriteria ? _self.doneCriteria : doneCriteria // ignore: cast_nullable_to_non_nullable
as String?,extra: freezed == extra ? _self.extra : extra // ignore: cast_nullable_to_non_nullable
as String?,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RoadmapItem].
extension RoadmapItemPatterns on RoadmapItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoadmapItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoadmapItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoadmapItem value)  $default,){
final _that = this;
switch (_that) {
case _RoadmapItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoadmapItem value)?  $default,){
final _that = this;
switch (_that) {
case _RoadmapItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String areaId,  RoadmapKind kind,  int? period,  String title,  String? how,  String? doneCriteria,  String? extra,  int sort)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoadmapItem() when $default != null:
return $default(_that.id,_that.areaId,_that.kind,_that.period,_that.title,_that.how,_that.doneCriteria,_that.extra,_that.sort);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String areaId,  RoadmapKind kind,  int? period,  String title,  String? how,  String? doneCriteria,  String? extra,  int sort)  $default,) {final _that = this;
switch (_that) {
case _RoadmapItem():
return $default(_that.id,_that.areaId,_that.kind,_that.period,_that.title,_that.how,_that.doneCriteria,_that.extra,_that.sort);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String areaId,  RoadmapKind kind,  int? period,  String title,  String? how,  String? doneCriteria,  String? extra,  int sort)?  $default,) {final _that = this;
switch (_that) {
case _RoadmapItem() when $default != null:
return $default(_that.id,_that.areaId,_that.kind,_that.period,_that.title,_that.how,_that.doneCriteria,_that.extra,_that.sort);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoadmapItem implements RoadmapItem {
  const _RoadmapItem({required this.id, required this.areaId, required this.kind, this.period, required this.title, this.how, this.doneCriteria, this.extra, this.sort = 0});
  factory _RoadmapItem.fromJson(Map<String, dynamic> json) => _$RoadmapItemFromJson(json);

@override final  String id;
@override final  String areaId;
@override final  RoadmapKind kind;
@override final  int? period;
@override final  String title;
@override final  String? how;
@override final  String? doneCriteria;
@override final  String? extra;
@override@JsonKey() final  int sort;

/// Create a copy of RoadmapItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoadmapItemCopyWith<_RoadmapItem> get copyWith => __$RoadmapItemCopyWithImpl<_RoadmapItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoadmapItemToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoadmapItem&&(identical(other.id, id) || other.id == id)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.period, period) || other.period == period)&&(identical(other.title, title) || other.title == title)&&(identical(other.how, how) || other.how == how)&&(identical(other.doneCriteria, doneCriteria) || other.doneCriteria == doneCriteria)&&(identical(other.extra, extra) || other.extra == extra)&&(identical(other.sort, sort) || other.sort == sort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,areaId,kind,period,title,how,doneCriteria,extra,sort);

@override
String toString() {
  return 'RoadmapItem(id: $id, areaId: $areaId, kind: $kind, period: $period, title: $title, how: $how, doneCriteria: $doneCriteria, extra: $extra, sort: $sort)';
}


}

/// @nodoc
abstract mixin class _$RoadmapItemCopyWith<$Res> implements $RoadmapItemCopyWith<$Res> {
  factory _$RoadmapItemCopyWith(_RoadmapItem value, $Res Function(_RoadmapItem) _then) = __$RoadmapItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String areaId, RoadmapKind kind, int? period, String title, String? how, String? doneCriteria, String? extra, int sort
});




}
/// @nodoc
class __$RoadmapItemCopyWithImpl<$Res>
    implements _$RoadmapItemCopyWith<$Res> {
  __$RoadmapItemCopyWithImpl(this._self, this._then);

  final _RoadmapItem _self;
  final $Res Function(_RoadmapItem) _then;

/// Create a copy of RoadmapItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? areaId = null,Object? kind = null,Object? period = freezed,Object? title = null,Object? how = freezed,Object? doneCriteria = freezed,Object? extra = freezed,Object? sort = null,}) {
  return _then(_RoadmapItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,areaId: null == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RoadmapKind,period: freezed == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as int?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,how: freezed == how ? _self.how : how // ignore: cast_nullable_to_non_nullable
as String?,doneCriteria: freezed == doneCriteria ? _self.doneCriteria : doneCriteria // ignore: cast_nullable_to_non_nullable
as String?,extra: freezed == extra ? _self.extra : extra // ignore: cast_nullable_to_non_nullable
as String?,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
