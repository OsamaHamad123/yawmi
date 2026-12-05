import 'package:flutter/material.dart';

import 'ds_icons.dart';

/// A Phosphor icon from [DsIcons] / [DsIconsFill] / [DsIconsBold].
///
/// Mirroring is baked into the icon data: only directional glyphs (arrows,
/// "next" carets, undo) flip in RTL (03 §8.1). Draw arrows in their LTR
/// form (e.g. `DsIcons.caretRight` for "next") and they point the right way
/// in Arabic. Decorative by default; pass [semanticLabel] when the icon
/// alone carries meaning.
class DsIcon extends StatelessWidget {
  const DsIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
}

/// A [DsDuotone] icon: the secondary glyph at [secondaryOpacity] under the
/// primary one, both in [color] unless [secondaryColor] is set.
class DsDuotoneIcon extends StatelessWidget {
  const DsDuotoneIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.secondaryColor,
    this.secondaryOpacity = 0.2,
  });

  final DsDuotone icon;
  final double? size;
  final Color? color;
  final Color? secondaryColor;
  final double secondaryOpacity;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: secondaryOpacity,
            child: Icon(
              icon.secondary,
              size: size,
              color: secondaryColor ?? color,
            ),
          ),
          Icon(icon.primary, size: size, color: color),
        ],
      ),
    );
  }
}
