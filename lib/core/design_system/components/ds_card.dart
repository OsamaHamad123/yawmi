import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_section_title.dart';

/// Surface card (radius 20, hairline border, flat).
///
/// Optional header ([title] + [trailing] / "see all" action), an area
/// accent stripe on the start edge ([areaId]) and a tap action.
class DsCard extends StatelessWidget {
  const DsCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.actionLabel,
    this.onAction,
    this.padding,
    this.onTap,
    this.areaId,
    this.color,
    this.semanticLabel,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Defaults to 16dp all around.
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  /// Life-area id (`religion`, `money`, ...): paints a 4dp stripe at start.
  final String? areaId;

  /// Background override (e.g. `primarySoft` for a highlighted card).
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final pad = padding ?? EdgeInsetsDirectional.all(ds.space.x4);
    // Cards whose rows bring their own side padding pass a padding with no
    // sides; the title still needs the standard inset, or it touches the edge.
    final sides = pad.resolve(Directionality.of(context));
    final titleInset = EdgeInsets.only(
      left: math.max(0, ds.space.x4 - sides.left),
      right: math.max(0, ds.space.x4 - sides.right),
    );
    Widget body = Padding(
      padding: pad,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Padding(
              padding: titleInset,
              child: DsSectionTitle(
                title!,
                trailing: trailing,
                actionLabel: actionLabel,
                onAction: onAction,
              ),
            ),
            SizedBox(height: ds.space.x3),
          ],
          child,
        ],
      ),
    );
    if (onTap != null) body = InkWell(onTap: onTap, child: body);
    if (areaId != null) {
      body = Stack(
        children: [
          body,
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: c.area(areaId)),
          ),
        ],
      );
    }
    final card = Material(
      color: color ?? c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: ds.radii.cardBorder,
        side: BorderSide(color: c.line),
      ),
      child: body,
    );
    if (semanticLabel == null) return card;
    return Semantics(container: true, label: semanticLabel, child: card);
  }
}
