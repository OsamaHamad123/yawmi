import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_button.dart';
import 'ds_haptics.dart';
import 'ds_motion.dart';

/// "What do I do now?" card (UX §4.2): an amber now-dot, one line of
/// context, at most ONE primary action (56dp, full width) and an optional
/// text link. When [title] / [actionLabel] change the content crossfades
/// (base duration), so the screen just swaps the data.
class DsNowCard extends StatelessWidget {
  const DsNowCard({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  /// "الظهر أذّن من ١٢ د".
  final String title;

  /// "العصر بعد ٢:٤٨".
  final String? subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final content = Column(
      key: ValueKey('$title|$actionLabel'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(top: ds.space.x2),
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: c.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SizedBox(width: ds.space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: ds.type.title),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: ds.type
                          .numeric(ds.type.body)
                          .copyWith(color: c.inkMuted),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (actionLabel != null && onAction != null) ...[
          SizedBox(height: ds.space.x4),
          DsButton(
            label: actionLabel!,
            icon: actionIcon,
            onPressed: onAction,
            size: DsButtonSize.large,
            expand: true,
            haptic: DsHaptic.log,
          ),
        ],
        if (secondaryLabel != null && onSecondary != null)
          Padding(
            padding: EdgeInsets.only(top: ds.space.x1),
            child: DsButton(
              label: secondaryLabel!,
              onPressed: onSecondary,
              variant: DsButtonVariant.ghost,
              size: DsButtonSize.small,
            ),
          ),
      ],
    );
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: ds.radii.cardBorder,
        side: BorderSide(color: c.line),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.all(ds.space.x4),
        child: AnimatedSize(
          duration: context.motionBase,
          curve: ds.motion.enter,
          alignment: AlignmentDirectional.topStart,
          child: AnimatedSwitcher(duration: context.motionBase, child: content),
        ),
      ),
    );
  }
}
