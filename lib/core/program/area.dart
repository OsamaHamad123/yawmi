import 'package:freezed_annotation/freezed_annotation.dart';

part 'area.freezed.dart';
part 'area.g.dart';

/// One of the 10 life areas (`areas` table). Read-only reference data.
@freezed
abstract class Area with _$Area {
  const factory Area({
    required String id,
    required String nameAr,
    required int sort,
    required int phaseStart,
    String? color,
  }) = _Area;

  factory Area.fromJson(Map<String, dynamic> json) => _$AreaFromJson(json);
}
