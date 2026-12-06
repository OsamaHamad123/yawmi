// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'day_log.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DayLog {

 String get userId;@DateOnlyConverter() DateTime get date; bool get fajr; bool get dhuhr; bool get asr; bool get maghrib; bool get isha; int get quranPages; bool get gym;/// Postgres `time` as `HH:mm:ss` (see [Dates.timeKey]).
 String? get sleepAt; String? get wakeAt; int get focusSessions; int get englishMinutes; String? get note;/// Prayers of this day prayed late, by name (`fajr` … `isha`), in
/// prayer order. Only meaningful when that prayer's boolean is true.
/// Column added by migration 20261206000400; synced in its own op (see
/// SupabaseDayRepository), so it never blocks the other columns.
 List<String> get latePrayers;/// English daily practice done today (K2), by id (`shadowing`,
/// `roleplay`, `writing`; see `EnglishCheck`). Replaces the minutes
/// stepper; [englishMinutes] stays for history. Column added by
/// migration 20261207000200; synced like [latePrayers] (see [gatedColumns]).
 List<String> get englishChecks;/// The one main task of this date (02-features B7), one line. Usually
/// written the evening before, in the Tomorrow card (E2).
/// Columns `main_task` / `main_task_done` / `energy` come from migration
/// 20261207000100 and are synced like [latePrayers] (see [gatedColumns]).
 String? get mainTask; bool get mainTaskDone;/// Self-rated energy 1..5 (B10), null = not answered.
 int? get energy;/// Tarawih prayed tonight (F4 Ramadan mode), a plain yes/no. Column
/// from migration 20261208000100; synced like [latePrayers].
 bool get tarawih;/// What kind of day this is (`DayMode.name`; null = normal). Column
/// from migration 20261210000100; synced like [latePrayers]. Read it
/// through [mode].
 String? get dayMode;/// Proposals, messages and follow-ups sent for work that day (plan v3:
/// "تواصلات اليوم X/3"). Column from migration 20261213000100; synced
/// like [latePrayers].
 int get outreach;/// Set by a DB trigger; never sent.
@JsonKey(includeToJson: false) DateTime? get updatedAt;
/// Create a copy of DayLog
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DayLogCopyWith<DayLog> get copyWith => _$DayLogCopyWithImpl<DayLog>(this as DayLog, _$identity);

  /// Serializes this DayLog to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DayLog&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.date, date) || other.date == date)&&(identical(other.fajr, fajr) || other.fajr == fajr)&&(identical(other.dhuhr, dhuhr) || other.dhuhr == dhuhr)&&(identical(other.asr, asr) || other.asr == asr)&&(identical(other.maghrib, maghrib) || other.maghrib == maghrib)&&(identical(other.isha, isha) || other.isha == isha)&&(identical(other.quranPages, quranPages) || other.quranPages == quranPages)&&(identical(other.gym, gym) || other.gym == gym)&&(identical(other.sleepAt, sleepAt) || other.sleepAt == sleepAt)&&(identical(other.wakeAt, wakeAt) || other.wakeAt == wakeAt)&&(identical(other.focusSessions, focusSessions) || other.focusSessions == focusSessions)&&(identical(other.englishMinutes, englishMinutes) || other.englishMinutes == englishMinutes)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.latePrayers, latePrayers)&&const DeepCollectionEquality().equals(other.englishChecks, englishChecks)&&(identical(other.mainTask, mainTask) || other.mainTask == mainTask)&&(identical(other.mainTaskDone, mainTaskDone) || other.mainTaskDone == mainTaskDone)&&(identical(other.energy, energy) || other.energy == energy)&&(identical(other.tarawih, tarawih) || other.tarawih == tarawih)&&(identical(other.dayMode, dayMode) || other.dayMode == dayMode)&&(identical(other.outreach, outreach) || other.outreach == outreach)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,userId,date,fajr,dhuhr,asr,maghrib,isha,quranPages,gym,sleepAt,wakeAt,focusSessions,englishMinutes,note,const DeepCollectionEquality().hash(latePrayers),const DeepCollectionEquality().hash(englishChecks),mainTask,mainTaskDone,energy,tarawih,dayMode,outreach,updatedAt]);

@override
String toString() {
  return 'DayLog(userId: $userId, date: $date, fajr: $fajr, dhuhr: $dhuhr, asr: $asr, maghrib: $maghrib, isha: $isha, quranPages: $quranPages, gym: $gym, sleepAt: $sleepAt, wakeAt: $wakeAt, focusSessions: $focusSessions, englishMinutes: $englishMinutes, note: $note, latePrayers: $latePrayers, englishChecks: $englishChecks, mainTask: $mainTask, mainTaskDone: $mainTaskDone, energy: $energy, tarawih: $tarawih, dayMode: $dayMode, outreach: $outreach, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $DayLogCopyWith<$Res>  {
  factory $DayLogCopyWith(DayLog value, $Res Function(DayLog) _then) = _$DayLogCopyWithImpl;
@useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime date, bool fajr, bool dhuhr, bool asr, bool maghrib, bool isha, int quranPages, bool gym, String? sleepAt, String? wakeAt, int focusSessions, int englishMinutes, String? note, List<String> latePrayers, List<String> englishChecks, String? mainTask, bool mainTaskDone, int? energy, bool tarawih, String? dayMode, int outreach,@JsonKey(includeToJson: false) DateTime? updatedAt
});




}
/// @nodoc
class _$DayLogCopyWithImpl<$Res>
    implements $DayLogCopyWith<$Res> {
  _$DayLogCopyWithImpl(this._self, this._then);

  final DayLog _self;
  final $Res Function(DayLog) _then;

/// Create a copy of DayLog
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? date = null,Object? fajr = null,Object? dhuhr = null,Object? asr = null,Object? maghrib = null,Object? isha = null,Object? quranPages = null,Object? gym = null,Object? sleepAt = freezed,Object? wakeAt = freezed,Object? focusSessions = null,Object? englishMinutes = null,Object? note = freezed,Object? latePrayers = null,Object? englishChecks = null,Object? mainTask = freezed,Object? mainTaskDone = null,Object? energy = freezed,Object? tarawih = null,Object? dayMode = freezed,Object? outreach = null,Object? updatedAt = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fajr: null == fajr ? _self.fajr : fajr // ignore: cast_nullable_to_non_nullable
as bool,dhuhr: null == dhuhr ? _self.dhuhr : dhuhr // ignore: cast_nullable_to_non_nullable
as bool,asr: null == asr ? _self.asr : asr // ignore: cast_nullable_to_non_nullable
as bool,maghrib: null == maghrib ? _self.maghrib : maghrib // ignore: cast_nullable_to_non_nullable
as bool,isha: null == isha ? _self.isha : isha // ignore: cast_nullable_to_non_nullable
as bool,quranPages: null == quranPages ? _self.quranPages : quranPages // ignore: cast_nullable_to_non_nullable
as int,gym: null == gym ? _self.gym : gym // ignore: cast_nullable_to_non_nullable
as bool,sleepAt: freezed == sleepAt ? _self.sleepAt : sleepAt // ignore: cast_nullable_to_non_nullable
as String?,wakeAt: freezed == wakeAt ? _self.wakeAt : wakeAt // ignore: cast_nullable_to_non_nullable
as String?,focusSessions: null == focusSessions ? _self.focusSessions : focusSessions // ignore: cast_nullable_to_non_nullable
as int,englishMinutes: null == englishMinutes ? _self.englishMinutes : englishMinutes // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,latePrayers: null == latePrayers ? _self.latePrayers : latePrayers // ignore: cast_nullable_to_non_nullable
as List<String>,englishChecks: null == englishChecks ? _self.englishChecks : englishChecks // ignore: cast_nullable_to_non_nullable
as List<String>,mainTask: freezed == mainTask ? _self.mainTask : mainTask // ignore: cast_nullable_to_non_nullable
as String?,mainTaskDone: null == mainTaskDone ? _self.mainTaskDone : mainTaskDone // ignore: cast_nullable_to_non_nullable
as bool,energy: freezed == energy ? _self.energy : energy // ignore: cast_nullable_to_non_nullable
as int?,tarawih: null == tarawih ? _self.tarawih : tarawih // ignore: cast_nullable_to_non_nullable
as bool,dayMode: freezed == dayMode ? _self.dayMode : dayMode // ignore: cast_nullable_to_non_nullable
as String?,outreach: null == outreach ? _self.outreach : outreach // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [DayLog].
extension DayLogPatterns on DayLog {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DayLog value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DayLog() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DayLog value)  $default,){
final _that = this;
switch (_that) {
case _DayLog():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DayLog value)?  $default,){
final _that = this;
switch (_that) {
case _DayLog() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime date,  bool fajr,  bool dhuhr,  bool asr,  bool maghrib,  bool isha,  int quranPages,  bool gym,  String? sleepAt,  String? wakeAt,  int focusSessions,  int englishMinutes,  String? note,  List<String> latePrayers,  List<String> englishChecks,  String? mainTask,  bool mainTaskDone,  int? energy,  bool tarawih,  String? dayMode,  int outreach, @JsonKey(includeToJson: false)  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DayLog() when $default != null:
return $default(_that.userId,_that.date,_that.fajr,_that.dhuhr,_that.asr,_that.maghrib,_that.isha,_that.quranPages,_that.gym,_that.sleepAt,_that.wakeAt,_that.focusSessions,_that.englishMinutes,_that.note,_that.latePrayers,_that.englishChecks,_that.mainTask,_that.mainTaskDone,_that.energy,_that.tarawih,_that.dayMode,_that.outreach,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @DateOnlyConverter()  DateTime date,  bool fajr,  bool dhuhr,  bool asr,  bool maghrib,  bool isha,  int quranPages,  bool gym,  String? sleepAt,  String? wakeAt,  int focusSessions,  int englishMinutes,  String? note,  List<String> latePrayers,  List<String> englishChecks,  String? mainTask,  bool mainTaskDone,  int? energy,  bool tarawih,  String? dayMode,  int outreach, @JsonKey(includeToJson: false)  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _DayLog():
return $default(_that.userId,_that.date,_that.fajr,_that.dhuhr,_that.asr,_that.maghrib,_that.isha,_that.quranPages,_that.gym,_that.sleepAt,_that.wakeAt,_that.focusSessions,_that.englishMinutes,_that.note,_that.latePrayers,_that.englishChecks,_that.mainTask,_that.mainTaskDone,_that.energy,_that.tarawih,_that.dayMode,_that.outreach,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @DateOnlyConverter()  DateTime date,  bool fajr,  bool dhuhr,  bool asr,  bool maghrib,  bool isha,  int quranPages,  bool gym,  String? sleepAt,  String? wakeAt,  int focusSessions,  int englishMinutes,  String? note,  List<String> latePrayers,  List<String> englishChecks,  String? mainTask,  bool mainTaskDone,  int? energy,  bool tarawih,  String? dayMode,  int outreach, @JsonKey(includeToJson: false)  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _DayLog() when $default != null:
return $default(_that.userId,_that.date,_that.fajr,_that.dhuhr,_that.asr,_that.maghrib,_that.isha,_that.quranPages,_that.gym,_that.sleepAt,_that.wakeAt,_that.focusSessions,_that.englishMinutes,_that.note,_that.latePrayers,_that.englishChecks,_that.mainTask,_that.mainTaskDone,_that.energy,_that.tarawih,_that.dayMode,_that.outreach,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DayLog extends DayLog {
  const _DayLog({required this.userId, @DateOnlyConverter() required this.date, this.fajr = false, this.dhuhr = false, this.asr = false, this.maghrib = false, this.isha = false, this.quranPages = 0, this.gym = false, this.sleepAt, this.wakeAt, this.focusSessions = 0, this.englishMinutes = 0, this.note, this.latePrayers = const <String>[], this.englishChecks = const <String>[], this.mainTask, this.mainTaskDone = false, this.energy, this.tarawih = false, this.dayMode, this.outreach = 0, @JsonKey(includeToJson: false) this.updatedAt}): super._();
  factory _DayLog.fromJson(Map<String, dynamic> json) => _$DayLogFromJson(json);

@override final  String userId;
@override@DateOnlyConverter() final  DateTime date;
@override@JsonKey() final  bool fajr;
@override@JsonKey() final  bool dhuhr;
@override@JsonKey() final  bool asr;
@override@JsonKey() final  bool maghrib;
@override@JsonKey() final  bool isha;
@override@JsonKey() final  int quranPages;
@override@JsonKey() final  bool gym;
/// Postgres `time` as `HH:mm:ss` (see [Dates.timeKey]).
@override final  String? sleepAt;
@override final  String? wakeAt;
@override@JsonKey() final  int focusSessions;
@override@JsonKey() final  int englishMinutes;
@override final  String? note;
/// Prayers of this day prayed late, by name (`fajr` … `isha`), in
/// prayer order. Only meaningful when that prayer's boolean is true.
/// Column added by migration 20261206000400; synced in its own op (see
/// SupabaseDayRepository), so it never blocks the other columns.
@override@JsonKey() final  List<String> latePrayers;
/// English daily practice done today (K2), by id (`shadowing`,
/// `roleplay`, `writing`; see `EnglishCheck`). Replaces the minutes
/// stepper; [englishMinutes] stays for history. Column added by
/// migration 20261207000200; synced like [latePrayers] (see [gatedColumns]).
@override@JsonKey() final  List<String> englishChecks;
/// The one main task of this date (02-features B7), one line. Usually
/// written the evening before, in the Tomorrow card (E2).
/// Columns `main_task` / `main_task_done` / `energy` come from migration
/// 20261207000100 and are synced like [latePrayers] (see [gatedColumns]).
@override final  String? mainTask;
@override@JsonKey() final  bool mainTaskDone;
/// Self-rated energy 1..5 (B10), null = not answered.
@override final  int? energy;
/// Tarawih prayed tonight (F4 Ramadan mode), a plain yes/no. Column
/// from migration 20261208000100; synced like [latePrayers].
@override@JsonKey() final  bool tarawih;
/// What kind of day this is (`DayMode.name`; null = normal). Column
/// from migration 20261210000100; synced like [latePrayers]. Read it
/// through [mode].
@override final  String? dayMode;
/// Proposals, messages and follow-ups sent for work that day (plan v3:
/// "تواصلات اليوم X/3"). Column from migration 20261213000100; synced
/// like [latePrayers].
@override@JsonKey() final  int outreach;
/// Set by a DB trigger; never sent.
@override@JsonKey(includeToJson: false) final  DateTime? updatedAt;

/// Create a copy of DayLog
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DayLogCopyWith<_DayLog> get copyWith => __$DayLogCopyWithImpl<_DayLog>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DayLogToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DayLog&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.date, date) || other.date == date)&&(identical(other.fajr, fajr) || other.fajr == fajr)&&(identical(other.dhuhr, dhuhr) || other.dhuhr == dhuhr)&&(identical(other.asr, asr) || other.asr == asr)&&(identical(other.maghrib, maghrib) || other.maghrib == maghrib)&&(identical(other.isha, isha) || other.isha == isha)&&(identical(other.quranPages, quranPages) || other.quranPages == quranPages)&&(identical(other.gym, gym) || other.gym == gym)&&(identical(other.sleepAt, sleepAt) || other.sleepAt == sleepAt)&&(identical(other.wakeAt, wakeAt) || other.wakeAt == wakeAt)&&(identical(other.focusSessions, focusSessions) || other.focusSessions == focusSessions)&&(identical(other.englishMinutes, englishMinutes) || other.englishMinutes == englishMinutes)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.latePrayers, latePrayers)&&const DeepCollectionEquality().equals(other.englishChecks, englishChecks)&&(identical(other.mainTask, mainTask) || other.mainTask == mainTask)&&(identical(other.mainTaskDone, mainTaskDone) || other.mainTaskDone == mainTaskDone)&&(identical(other.energy, energy) || other.energy == energy)&&(identical(other.tarawih, tarawih) || other.tarawih == tarawih)&&(identical(other.dayMode, dayMode) || other.dayMode == dayMode)&&(identical(other.outreach, outreach) || other.outreach == outreach)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,userId,date,fajr,dhuhr,asr,maghrib,isha,quranPages,gym,sleepAt,wakeAt,focusSessions,englishMinutes,note,const DeepCollectionEquality().hash(latePrayers),const DeepCollectionEquality().hash(englishChecks),mainTask,mainTaskDone,energy,tarawih,dayMode,outreach,updatedAt]);

@override
String toString() {
  return 'DayLog(userId: $userId, date: $date, fajr: $fajr, dhuhr: $dhuhr, asr: $asr, maghrib: $maghrib, isha: $isha, quranPages: $quranPages, gym: $gym, sleepAt: $sleepAt, wakeAt: $wakeAt, focusSessions: $focusSessions, englishMinutes: $englishMinutes, note: $note, latePrayers: $latePrayers, englishChecks: $englishChecks, mainTask: $mainTask, mainTaskDone: $mainTaskDone, energy: $energy, tarawih: $tarawih, dayMode: $dayMode, outreach: $outreach, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$DayLogCopyWith<$Res> implements $DayLogCopyWith<$Res> {
  factory _$DayLogCopyWith(_DayLog value, $Res Function(_DayLog) _then) = __$DayLogCopyWithImpl;
@override @useResult
$Res call({
 String userId,@DateOnlyConverter() DateTime date, bool fajr, bool dhuhr, bool asr, bool maghrib, bool isha, int quranPages, bool gym, String? sleepAt, String? wakeAt, int focusSessions, int englishMinutes, String? note, List<String> latePrayers, List<String> englishChecks, String? mainTask, bool mainTaskDone, int? energy, bool tarawih, String? dayMode, int outreach,@JsonKey(includeToJson: false) DateTime? updatedAt
});




}
/// @nodoc
class __$DayLogCopyWithImpl<$Res>
    implements _$DayLogCopyWith<$Res> {
  __$DayLogCopyWithImpl(this._self, this._then);

  final _DayLog _self;
  final $Res Function(_DayLog) _then;

/// Create a copy of DayLog
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? date = null,Object? fajr = null,Object? dhuhr = null,Object? asr = null,Object? maghrib = null,Object? isha = null,Object? quranPages = null,Object? gym = null,Object? sleepAt = freezed,Object? wakeAt = freezed,Object? focusSessions = null,Object? englishMinutes = null,Object? note = freezed,Object? latePrayers = null,Object? englishChecks = null,Object? mainTask = freezed,Object? mainTaskDone = null,Object? energy = freezed,Object? tarawih = null,Object? dayMode = freezed,Object? outreach = null,Object? updatedAt = freezed,}) {
  return _then(_DayLog(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fajr: null == fajr ? _self.fajr : fajr // ignore: cast_nullable_to_non_nullable
as bool,dhuhr: null == dhuhr ? _self.dhuhr : dhuhr // ignore: cast_nullable_to_non_nullable
as bool,asr: null == asr ? _self.asr : asr // ignore: cast_nullable_to_non_nullable
as bool,maghrib: null == maghrib ? _self.maghrib : maghrib // ignore: cast_nullable_to_non_nullable
as bool,isha: null == isha ? _self.isha : isha // ignore: cast_nullable_to_non_nullable
as bool,quranPages: null == quranPages ? _self.quranPages : quranPages // ignore: cast_nullable_to_non_nullable
as int,gym: null == gym ? _self.gym : gym // ignore: cast_nullable_to_non_nullable
as bool,sleepAt: freezed == sleepAt ? _self.sleepAt : sleepAt // ignore: cast_nullable_to_non_nullable
as String?,wakeAt: freezed == wakeAt ? _self.wakeAt : wakeAt // ignore: cast_nullable_to_non_nullable
as String?,focusSessions: null == focusSessions ? _self.focusSessions : focusSessions // ignore: cast_nullable_to_non_nullable
as int,englishMinutes: null == englishMinutes ? _self.englishMinutes : englishMinutes // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,latePrayers: null == latePrayers ? _self.latePrayers : latePrayers // ignore: cast_nullable_to_non_nullable
as List<String>,englishChecks: null == englishChecks ? _self.englishChecks : englishChecks // ignore: cast_nullable_to_non_nullable
as List<String>,mainTask: freezed == mainTask ? _self.mainTask : mainTask // ignore: cast_nullable_to_non_nullable
as String?,mainTaskDone: null == mainTaskDone ? _self.mainTaskDone : mainTaskDone // ignore: cast_nullable_to_non_nullable
as bool,energy: freezed == energy ? _self.energy : energy // ignore: cast_nullable_to_non_nullable
as int?,tarawih: null == tarawih ? _self.tarawih : tarawih // ignore: cast_nullable_to_non_nullable
as bool,dayMode: freezed == dayMode ? _self.dayMode : dayMode // ignore: cast_nullable_to_non_nullable
as String?,outreach: null == outreach ? _self.outreach : outreach // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
