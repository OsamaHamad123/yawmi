import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_motion.dart';

/// Today's habit tile (Quran, gym, wake/sleep, focus, English, expense):
/// icon, small title, big value, optional caption. >= 96dp tall.
///
/// Tap = the quick action (+1, toggle gym, log now); long-press = its sheet.
/// [done] fills it with `primarySoft` + primary border and switches to
/// [activeIcon] (Phosphor Fill). [highlight] adds the amber now-dot (e.g.
/// "today is gym day"). Give TalkBack the full sentence in [semanticLabel]
/// and extra actions ("نقّص", "عدّل") in [semanticActions].
class DsHabitTile extends StatelessWidget {
  const DsHabitTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    this.activeIcon,
    this.caption,
    this.done = false,
    this.highlight = false,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.semanticHint,
    this.semanticActions = const {},
    this.haptic = DsHaptic.selection,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String title;

  /// Already formatted, Arabic digits ("٢", "٦:٤٠", "١٢٠ ج.م").
  final String value;
  final String? caption;
  final bool done;
  final bool highlight;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final String? semanticHint;
  final Map<String, VoidCallback> semanticActions;
  final DsHaptic haptic;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return Semantics(
      button: true,
      toggled: done ? true : null,
      label: semanticLabel ?? '$title، $value',
      hint: semanticHint,
      customSemanticsActions: {
        for (final e in semanticActions.entries)
          CustomSemanticsAction(label: e.key): e.value,
      },
      excludeSemantics: true,
      onTap: onTap == null ? null : _tap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: context.motionPulse,
        curve: ds.motion.enter,
        constraints: const BoxConstraints(minHeight: 96),
        decoration: BoxDecoration(
          color: done ? c.primarySoft : c.surface,
          borderRadius: ds.radii.cardBorder,
          border: Border.all(color: done ? c.primary : c.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: ds.radii.cardBorder,
            onTap: onTap == null ? null : _tap,
            onLongPress: onLongPress == null
                ? null
                : () {
                    DsHaptics.longPress();
                    onLongPress!();
                  },
            child: Padding(
              padding: EdgeInsetsDirectional.all(ds.space.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      DsIcon(
                        done ? (activeIcon ?? icon) : icon,
                        size: 24,
                        color: c.primary,
                      ),
                      const Spacer(),
                      if (highlight)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: ds.space.x2),
                  Text(title, style: ds.type.label.copyWith(color: c.inkMuted)),
                  Text(value, style: ds.type.numeric(ds.type.headline)),
                  if (caption != null)
                    Text(
                      caption!,
                      style: ds.type.caption.copyWith(color: c.inkMuted),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _tap() {
    haptic.play();
    onTap!();
  }
}
