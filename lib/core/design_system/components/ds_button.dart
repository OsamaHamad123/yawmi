import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';

enum DsButtonVariant {
  /// Filled indigo: the one main action of a screen / sheet.
  primary,

  /// `surface2` + ink: "−", cancel, routine deletes (brand: no warning color).
  secondary,

  /// Text only, primary color: links, "see all", secondary sheet actions.
  ghost,

  /// Filled error color: irreversible confirmations only (sign out, wipe
  /// data). Deleting an expense row is NOT danger: use secondary + undo.
  danger,
}

enum DsButtonSize {
  /// 48dp, tight padding (inline actions).
  small,

  /// 48dp.
  medium,

  /// 56dp, bigger label: frequent actions (NowCard, sheet confirm).
  large,
}

/// The app's button. Never shorter than 48dp; grows with the text scale.
class DsButton extends StatelessWidget {
  const DsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = DsButtonVariant.primary,
    this.size = DsButtonSize.medium,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.semanticLabel,
    this.haptic = DsHaptic.none,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final DsButtonVariant variant;
  final DsButtonSize size;

  /// Leading icon (Phosphor, not mirrored).
  final IconData? icon;

  /// Shows a spinner, keeps the width and ignores taps.
  final bool loading;

  /// Full available width.
  final bool expand;
  final String? semanticLabel;
  final DsHaptic haptic;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    var (bg, fg) = switch (variant) {
      DsButtonVariant.primary => (c.primary, c.onPrimary),
      DsButtonVariant.secondary => (c.surface2, c.ink),
      DsButtonVariant.ghost => (Colors.transparent, c.primary),
      DsButtonVariant.danger => (c.error, c.onError),
    };
    if (onPressed == null) {
      if (bg != Colors.transparent) bg = c.surface2;
      fg = c.inkMuted;
    }
    final large = size == DsButtonSize.large;
    final height = large ? ds.space.frequentTouch : ds.space.minTouch;
    final hPad = switch (size) {
      DsButtonSize.small => ds.space.x3,
      DsButtonSize.medium => ds.space.x5,
      DsButtonSize.large => ds.space.x6,
    };
    final style = (large ? ds.type.bodyL : ds.type.label).copyWith(
      color: fg,
      fontWeight: FontWeight.w600,
      height: 1.3,
    );

    Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          DsIcon(icon!, size: large ? 22 : 20, color: fg),
          SizedBox(width: ds.space.x2),
        ],
        Flexible(
          child: Text(label, textAlign: TextAlign.center, style: style),
        ),
      ],
    );
    if (loading) {
      content = Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, child: content),
          SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          ),
        ],
      );
    }

    final VoidCallback? tap = _enabled
        ? () {
            haptic.play();
            onPressed!();
          }
        : null;
    final button = Semantics(
      button: true,
      enabled: _enabled,
      onTap: tap,
      label: semanticLabel ?? label,
      value: loading ? DsStrings.loading : null,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: ds.radii.buttonBorder),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height, minWidth: height),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: hPad,
                vertical: ds.space.x2,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
