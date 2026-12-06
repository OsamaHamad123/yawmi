import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';
import 'ds_motion.dart';

/// Selectable chip (filter / choice / category).
///
/// Selected state is shown by fill + border + a check (or the icon in Fill
/// style), never by color alone. With [areaId] it becomes the area-colored
/// variant: a color dot, and an area tint when selected. The label stays ink.
/// Disabled chips ([enabled] false) are drawn at 40% (e.g. categories before
/// an amount exists) and ignore [onSelected]; use [onDisabledTap] to explain
/// why ("اكتب المبلغ أول").
class DsChip extends StatelessWidget {
  const DsChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onSelected,
    this.icon,
    this.selectedIcon,
    this.areaId,
    this.large = false,
    this.enabled = true,
    this.onDisabledTap,
    this.semanticLabel,
    this.haptic = DsHaptic.selection,
    this.onLongPress,
    this.onLongPressHint,
  });

  final String label;
  final bool selected;

  /// Called with the new selected value (`!selected`).
  final ValueChanged<bool>? onSelected;

  /// Regular-weight Phosphor icon; [selectedIcon] (e.g. the Fill variant)
  /// replaces it when selected.
  final IconData? icon;
  final IconData? selectedIcon;
  final String? areaId;

  /// 56dp tall (expense categories) instead of 48dp.
  final bool large;
  final bool enabled;
  final VoidCallback? onDisabledTap;
  final String? semanticLabel;
  final DsHaptic haptic;

  /// Optional second action (e.g. "save and keep adding"). Exposed to
  /// TalkBack with [onLongPressHint], unlike a wrapping GestureDetector.
  final VoidCallback? onLongPress;
  final String? onLongPressHint;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final area = areaId == null ? null : c.area(areaId);
    final bg = selected ? (area?.withValues(alpha: 0.12) ?? c.primarySoft) : c.surface;
    final border = selected ? (area ?? c.primary) : c.line;
    final iconColor = area ?? c.primary;

    final Widget? lead = switch ((icon, area, selected)) {
      (final IconData i, _, _) => DsIcon(
        selected ? (selectedIcon ?? i) : i,
        size: 20,
        color: iconColor,
      ),
      (null, final Color a, _) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: a, shape: BoxShape.circle),
      ),
      (null, null, true) => DsIcon(DsIconsBold.check, size: 16, color: c.primary),
      _ => null,
    };

    final tappable = enabled ? onSelected != null : onDisabledTap != null;
    final VoidCallback? tap = !tappable
        ? null
        : () {
            if (!enabled) return onDisabledTap!();
            haptic.play();
            onSelected!(!selected);
          };
    return Semantics(
      button: true,
      onTap: tap,
      onLongPress: onLongPress,
      onLongPressHint: onLongPress == null ? null : onLongPressHint,
      selected: selected,
      enabled: enabled && onSelected != null,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.4,
        duration: context.motionFast,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: ds.radii.chipBorder,
            side: BorderSide(color: border, width: selected ? 1.5 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tap,
            onLongPress: onLongPress,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: large ? ds.space.frequentTouch : ds.space.minTouch,
                minWidth: ds.space.minTouch,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: ds.space.x3,
                  vertical: ds.space.x1,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (lead != null) ...[lead, SizedBox(width: ds.space.x2)],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: ds.type.label.copyWith(color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
