import 'package:freezed_annotation/freezed_annotation.dart';

part 'roadmap_item.freezed.dart';
part 'roadmap_item.g.dart';

/// `roadmap_items.kind`: weekly steps (weeks 1–13), monthly steps
/// (months 4–12) and milestones (no period).
enum RoadmapKind { week, month, milestone }

/// One step of the 12-month plan (`roadmap_items`). Read-only seed data.
/// Cache: LocalStore box `roadmap`, key = id.
@freezed
abstract class RoadmapItem with _$RoadmapItem {
  const factory RoadmapItem({
    required String id,
    required String areaId,
    required RoadmapKind kind,
    int? period,
    required String title,
    String? how,
    String? doneCriteria,
    String? extra,
    @Default(0) int sort,
  }) = _RoadmapItem;

  factory RoadmapItem.fromJson(Map<String, dynamic> json) => _$RoadmapItemFromJson(json);
}
