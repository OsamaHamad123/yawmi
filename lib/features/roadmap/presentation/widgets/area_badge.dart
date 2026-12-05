import 'package:flutter/material.dart';

import '../../../../core/program/area.dart';
import '../../../../core/theme/app_colors.dart';

/// Colored dot + area name, used as a group header and on task tiles.
class AreaBadge extends StatelessWidget {
  const AreaBadge({super.key, required this.area, this.dense = false});

  final Area area;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fromHex(area.color);
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: dense ? 8 : 12,
          height: dense ? 8 : 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: dense ? 4 : 8),
        Flexible(
          child: Text(
            area.nameAr,
            overflow: TextOverflow.ellipsis,
            style: dense
                ? theme.textTheme.labelMedium?.copyWith(color: color)
                : theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
