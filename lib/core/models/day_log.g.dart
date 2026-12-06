// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DayLog _$DayLogFromJson(Map<String, dynamic> json) => _DayLog(
  userId: json['user_id'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  fajr: json['fajr'] as bool? ?? false,
  dhuhr: json['dhuhr'] as bool? ?? false,
  asr: json['asr'] as bool? ?? false,
  maghrib: json['maghrib'] as bool? ?? false,
  isha: json['isha'] as bool? ?? false,
  quranPages: (json['quran_pages'] as num?)?.toInt() ?? 0,
  gym: json['gym'] as bool? ?? false,
  sleepAt: json['sleep_at'] as String?,
  wakeAt: json['wake_at'] as String?,
  focusSessions: (json['focus_sessions'] as num?)?.toInt() ?? 0,
  englishMinutes: (json['english_minutes'] as num?)?.toInt() ?? 0,
  note: json['note'] as String?,
  latePrayers:
      (json['late_prayers'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  englishChecks:
      (json['english_checks'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  mainTask: json['main_task'] as String?,
  mainTaskDone: json['main_task_done'] as bool? ?? false,
  energy: (json['energy'] as num?)?.toInt(),
  tarawih: json['tarawih'] as bool? ?? false,
  dayMode: json['day_mode'] as String?,
  outreach: (json['outreach'] as num?)?.toInt() ?? 0,
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$DayLogToJson(_DayLog instance) => <String, dynamic>{
  'user_id': instance.userId,
  'date': const DateOnlyConverter().toJson(instance.date),
  'fajr': instance.fajr,
  'dhuhr': instance.dhuhr,
  'asr': instance.asr,
  'maghrib': instance.maghrib,
  'isha': instance.isha,
  'quran_pages': instance.quranPages,
  'gym': instance.gym,
  'sleep_at': instance.sleepAt,
  'wake_at': instance.wakeAt,
  'focus_sessions': instance.focusSessions,
  'english_minutes': instance.englishMinutes,
  'note': instance.note,
  'late_prayers': instance.latePrayers,
  'english_checks': instance.englishChecks,
  'main_task': instance.mainTask,
  'main_task_done': instance.mainTaskDone,
  'energy': instance.energy,
  'tarawih': instance.tarawih,
  'day_mode': instance.dayMode,
  'outreach': instance.outreach,
};
