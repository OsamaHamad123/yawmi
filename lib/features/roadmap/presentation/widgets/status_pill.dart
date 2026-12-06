import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/item_status.dart';

/// 3-state status (لسا / ماشي / خلص). A tap cycles to the next state.
/// The state is told by icon + word + fill, never by color alone.
/// Shared by the Week tab and the area detail page.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, required this.onTap, this.onLongPress});

  final ItemStatus status;
  final VoidCallback? onTap;

  /// Jumps to done (or back to todo from done): see [ItemStatus.jump].
  final VoidCallback? onLongPress;

  static String label(ItemStatus s) => switch (s) {
    ItemStatus.todo => RoadmapStrings.statusTodo,
    ItemStatus.doing => RoadmapStrings.statusDoing,
    ItemStatus.done => RoadmapStrings.statusDone,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final (icon, bg, fg) = switch (status) {
      ItemStatus.todo => (DsIcons.circle, c.surface2, c.inkMuted),
      ItemStatus.doing => (DsIcons.circleHalf, c.primarySoft, c.primary),
      ItemStatus.done => (DsIconsFill.checkCircle, c.success.withValues(alpha: 0.14), c.success),
    };
    return Semantics(
      button: onTap != null,
      label: RoadmapStrings.statusA11y(label(status)),
      hint: onTap == null ? null : RoadmapStrings.tapToChange,
      onLongPressHint: onLongPress == null
          ? null
          : RoadmapStrings.longPressJump(done: status == ItemStatus.done),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                status.next == ItemStatus.done ? DsHaptics.success() : DsHaptics.selection();
                onTap!();
              },
        onLongPress: onLongPress == null
            ? null
            : () {
                status.jump == ItemStatus.done ? DsHaptics.success() : DsHaptics.selection();
                onLongPress!();
              },
        borderRadius: BorderRadius.circular(ds.radii.pill),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ds.space.minTouch, minWidth: ds.space.minTouch),
          child: Center(
            child: AnimatedContainer(
              duration: context.motionFast,
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.x3,
                vertical: ds.space.x1,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(ds.radii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsIcon(icon, size: 16, color: fg),
                  SizedBox(width: ds.space.x1),
                  Text(label(status), style: ds.type.label.copyWith(color: c.ink)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
