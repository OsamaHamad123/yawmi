import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'week_focus.freezed.dart';
part 'week_focus.g.dart';

/// H6 / H1: the 0–3 roadmap items picked on Friday as the focus of the
/// week starting [weekStart] (`week_plans` table, migration
/// 20261209000200). Cache: LocalStore box `week_plans`, key = date key.
/// Plain lists (like DayLog): the generated unmodifiable-list constructor
/// does not compile with a `@Default` list here.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class WeekFocus with _$WeekFocus {
  const factory WeekFocus({
    required String userId,
    @DateOnlyConverter() required DateTime weekStart,

    /// `roadmap_items.id`, in the order picked.
    @Default(<String>[]) List<String> focusItemIds,
  }) = _WeekFocus;

  factory WeekFocus.fromJson(Map<String, dynamic> json) => _$WeekFocusFromJson(json);
}
