import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';

/// Settings-style row with a switch: the whole row toggles.
///
/// Brand rule: switches are for settings only. For habit logging (gym) use
/// [DsHabitTile] instead.
class DsToggleTile extends StatelessWidget {
  const DsToggleTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;
  final IconData? icon;

  void _toggle() {
    DsHaptics.selection();
    onChanged!(!value);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final enabled = onChanged != null;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? _toggle : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ds.space.frequentTouch),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: ds.space.x4,
              vertical: ds.space.x2,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  DsIcon(
                    icon!,
                    size: 24,
                    color: enabled ? c.primary : c.inkMuted,
                  ),
                  SizedBox(width: ds.space.x3),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: ds.type.bodyL.copyWith(
                          color: enabled ? c.ink : c.inkMuted,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: ds.type.caption.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: ds.space.x3),
                Switch(
                  value: value,
                  onChanged: enabled ? (_) => _toggle() : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
