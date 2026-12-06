import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../l10n/design_system_strings.dart';
import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';

/// List row: leading icon, title, subtitle, trailing value/widget.
///
/// Swipe-to-delete: pass [onDelete] and a stable [deleteKey] (e.g.
/// `ValueKey(expense.id)`). The gesture is "drag toward the start" (to the
/// right in Arabic, UX §8.1); the revealed background is neutral
/// (`surface2` + trash), never red. TalkBack gets a "حذف" custom action as
/// the visible alternative to the gesture. Show an undo snackbar from
/// [onDelete] (see `showDsUndoSnackBar`).
class DsListRow extends StatelessWidget {
  const DsListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.leadingColor,
    this.leading,
    this.trailingText,
    this.trailing,
    this.onTap,
    this.onDelete,
    this.deleteKey,
    this.deleteLabel = DsStrings.delete,
  }) : assert(onDelete == null || deleteKey != null, 'Swipe-to-delete needs a stable deleteKey');

  final String title;
  final String? subtitle;

  /// Drawn in a 40dp soft circle tinted with [leadingColor] (default primary).
  final IconData? leadingIcon;
  final Color? leadingColor;

  /// Custom leading widget (wins over [leadingIcon]).
  final Widget? leading;

  /// Value at the end (amount, time), tabular figures. Already Arabic digits.
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final Key? deleteKey;
  final String deleteLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final tint = leadingColor ?? c.primary;
    final lead =
        leading ??
        (leadingIcon == null
            ? null
            : Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: DsIcon(leadingIcon!, size: 22, color: tint),
              ));

    Widget row = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ds.space.frequentTouch),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: ds.space.x4,
              vertical: ds.space.x2,
            ),
            child: Row(
              children: [
                if (lead != null) ...[ExcludeSemantics(child: lead), SizedBox(width: ds.space.x3)],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: ds.type.bodyL),
                      if (subtitle != null)
                        Text(subtitle!, style: ds.type.caption.copyWith(color: c.inkMuted)),
                    ],
                  ),
                ),
                if (trailingText != null) ...[
                  SizedBox(width: ds.space.x3),
                  // Capped at 40% of the row: at 2x text a long amount wraps
                  // instead of pushing the row past its edge, and at 1x it
                  // still sits right at the edge (no flex slot).
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                    child: Text(trailingText!, style: ds.type.numeric(ds.type.label)),
                  ),
                ],
                if (trailing != null) ...[SizedBox(width: ds.space.x2), trailing!],
              ],
            ),
          ),
        ),
      ),
    );

    row = Semantics(
      container: true,
      customSemanticsActions: onDelete == null
          ? null
          : {CustomSemanticsAction(label: deleteLabel): _delete},
      child: MergeSemantics(child: row),
    );

    if (onDelete == null) return row;
    return Dismissible(
      key: deleteKey!,
      // endToStart = against the reading direction = toward the right in RTL.
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(),
      background: Container(
        color: c.surface2,
        alignment: AlignmentDirectional.centerEnd,
        padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DsIcon(DsIcons.trash, color: c.ink, size: 22),
            SizedBox(width: ds.space.x2),
            Text(deleteLabel, style: ds.type.label),
          ],
        ),
      ),
      child: row,
    );
  }

  void _delete() {
    DsHaptics.log();
    onDelete!();
  }
}
