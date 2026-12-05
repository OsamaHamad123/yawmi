import 'package:flutter/material.dart';

import '../../../roadmap/domain/item_status.dart';
import '../../../roadmap/presentation/widgets/area_badge.dart';
import '../../../roadmap/presentation/widgets/roadmap_item_card.dart';
import '../week_state.dart';

/// An active area's header + its items for this week.
class AreaItemsGroup extends StatelessWidget {
  const AreaItemsGroup({
    super.key,
    required this.group,
    required this.statusOf,
    required this.onCycleStatus,
  });

  final AreaItems group;
  final ItemStatus Function(String itemId) statusOf;
  final void Function(String itemId) onCycleStatus;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: AreaBadge(area: group.area),
        ),
        for (final item in group.items)
          RoadmapItemCard(
            key: ValueKey(item.id),
            item: item,
            status: statusOf(item.id),
            onCycleStatus: () => onCycleStatus(item.id),
          ),
      ],
    ),
  );
}
