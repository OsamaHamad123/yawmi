import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';

enum DsIconButtonVariant {
  /// No background.
  plain,

  /// `surface2` circle (e.g. "−" in a compact stepper, close in a sheet).
  tonal,

  /// Primary filled circle.
  filled,
}

/// Icon-only button. Touch target is always >= 48dp even if the visual
/// [size] is smaller. [semanticLabel] is required: it is the TalkBack label
/// and the tooltip (an icon alone is not accessible).
class DsIconButton extends StatelessWidget {
  const DsIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = DsIconButtonVariant.plain,
    this.size = 48,
    this.iconSize = 24,
    this.color,
    this.selected,
    this.haptic = DsHaptic.none,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final DsIconButtonVariant variant;

  /// Visual diameter. The tap area is `max(size, minTouch)`.
  final double size;
  final double iconSize;

  /// Icon color override (plain variant).
  final Color? color;

  /// Toggle buttons: exposes the selected state to TalkBack.
  final bool? selected;
  final DsHaptic haptic;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final enabled = onPressed != null;
    var (bg, fg) = switch (variant) {
      DsIconButtonVariant.plain => (Colors.transparent, color ?? c.ink),
      DsIconButtonVariant.tonal => (c.surface2, color ?? c.ink),
      DsIconButtonVariant.filled => (c.primary, c.onPrimary),
    };
    if (!enabled) {
      fg = c.inkMuted.withValues(alpha: 0.6);
      if (variant == DsIconButtonVariant.filled) bg = c.surface2;
    }
    final touch = size < ds.space.minTouch ? ds.space.minTouch : size;

    final VoidCallback? tap = enabled
        ? () {
            haptic.play();
            onPressed!();
          }
        : null;
    return Semantics(
      button: true,
      enabled: enabled,
      onTap: tap,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: semanticLabel,
        excludeFromSemantics: true,
        child: SizedBox.square(
          dimension: touch,
          child: Center(
            child: Material(
              color: bg,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: tap,
                child: SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: DsIcon(icon, size: iconSize, color: fg),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
