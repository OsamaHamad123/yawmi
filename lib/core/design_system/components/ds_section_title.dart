import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';

/// Section heading: title at the start, optional "see all ‹" action or any
/// [trailing] widget at the end. Exposed to TalkBack as a header.
class DsSectionTitle extends StatelessWidget {
  const DsSectionTitle(
    this.title, {
    super.key,
    this.trailing,
    this.actionLabel,
    this.onAction,
    this.large = false,
  });

  final String title;
  final Widget? trailing;

  /// E.g. "كلها". Shown with a mirrored caret when [onAction] is set.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Headline size (screen-level sections) instead of card-title size.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: large ? ds.type.headline : ds.type.title),
          ),
        ),
        ?trailing,
        if (actionLabel != null && onAction != null)
          _Action(label: actionLabel!, onTap: onAction!),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: ds.radii.buttonBorder,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: ds.space.minTouch,
            minWidth: ds.space.minTouch,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: ds.type.label.copyWith(color: ds.colors.primary),
                ),
                SizedBox(width: ds.space.x1),
                // caretRight mirrored in RTL -> points left ("next" in Arabic).
                DsIcon(
                  DsIconsBold.caretRight,
                  size: 14,
                  color: ds.colors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
