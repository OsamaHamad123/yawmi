// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quran_progress.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuranProgress _$QuranProgressFromJson(Map<String, dynamic> json) =>
    _QuranProgress(
      userId: json['user_id'] as String,
      khatmaStarted: const DateOnlyConverter().fromJson(
        json['khatma_started'] as String,
      ),
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      khatmasDone: (json['khatmas_done'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$QuranProgressToJson(
  _QuranProgress instance,
) => <String, dynamic>{
  'user_id': instance.userId,
  'khatma_started': const DateOnlyConverter().toJson(instance.khatmaStarted),
  'current_page': instance.currentPage,
  'khatmas_done': instance.khatmasDone,
};
