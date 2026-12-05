import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../tokens/tokens.dart';

enum DaabMarkVariant {
  /// On paper / surface: indigo ground + stem + small leaf, amber big leaf.
  /// Follows light/dark (primary + accent tokens).
  color,

  /// The app-icon tile: deep-indigo rounded square, paper stem, amber leaf.
  /// Same in both themes.
  tile,

  /// One color, no amber (Android themed icon, notification, watermark).
  mono,
}

/// The Daab sprout mark (brand direction C, `docs/redesign/brand/
/// icon-c-sprout.svg`): ground line, stem, two leaves; the big amber leaf is
/// "what grows today". Drawn as vectors from the SVG's 108-unit grid so it
/// is crisp at any size and needs no asset.
class DaabMark extends StatelessWidget {
  const DaabMark({
    super.key,
    this.size = 40,
    this.variant = DaabMarkVariant.color,
    this.color,
    this.semanticLabel = DsStrings.appMark,
  });

  final double size;
  final DaabMarkVariant variant;

  /// [DaabMarkVariant.mono] color (defaults to ink).
  final Color? color;

  /// Null = decorative (excluded from TalkBack).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    final (Color? tile, Color stroke, Color leaf) = switch (variant) {
      DaabMarkVariant.color => (null, c.primary, c.accent),
      DaabMarkVariant.tile => (
        Palette.indigoDeep,
        Palette.paper,
        Palette.amber,
      ),
      DaabMarkVariant.mono => (null, color ?? c.ink, color ?? c.ink),
    };
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _SproutPainter(tile: tile, stroke: stroke, leaf: leaf),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(image: true, label: semanticLabel, child: paint);
  }
}

class _SproutPainter extends CustomPainter {
  _SproutPainter({
    required this.tile,
    required this.stroke,
    required this.leaf,
  });

  final Color? tile;
  final Color stroke;
  final Color leaf;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (tile != null) {
      // Full 108 grid with the icon's rounded tile (radius 26/108).
      final s = size.width / 108;
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(26 * s)),
          Paint()..color = tile!,
        )
        ..scale(s);
    } else {
      // Crop to the mark itself (x 29..81, y 26..78 of the 108 grid).
      final s = size.width / 52;
      canvas
        ..scale(s)
        ..translate(-29, -26);
    }
    final line = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(38, 73), const Offset(70, 73), line) // ground
      ..drawLine(const Offset(54, 73), const Offset(54, 52), line) // stem
      ..drawPath(
        // small leaf: M54 58 Q38 58 35 43 Q50 42 54 58 Z
        Path()
          ..moveTo(54, 58)
          ..quadraticBezierTo(38, 58, 35, 43)
          ..quadraticBezierTo(50, 42, 54, 58)
          ..close(),
        Paint()..color = stroke,
      )
      ..drawPath(
        // big leaf: M54 48 Q56 30 75 30 Q74 48 54 48 Z
        Path()
          ..moveTo(54, 48)
          ..quadraticBezierTo(56, 30, 75, 30)
          ..quadraticBezierTo(74, 48, 54, 48)
          ..close(),
        Paint()..color = leaf,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SproutPainter old) =>
      old.tile != tile || old.stroke != stroke || old.leaf != leaf;
}
