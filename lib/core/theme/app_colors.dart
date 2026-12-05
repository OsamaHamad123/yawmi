import 'package:flutter/material.dart';

import '../design_system/tokens/palette.dart';

/// Legacy v1 color names, kept so existing screens compile. Each one now
/// points at the Daab palette. New code: use `context.ds.colors` instead
/// (it follows light/dark automatically).
abstract final class AppColors {
  // v1 "teal" was the primary; v1 "coral" was the accent.
  static const teal = Palette.indigo;
  static const tealDark = Palette.indigoLight;
  static const coral = Palette.amber;
  static const coralDark = Palette.amberDark;
  static const sand = Palette.paper;
  static const sandDark = Palette.night;
  static const surface = Palette.white;
  static const surfaceDark = Palette.nightSurface;
  static const ink = Palette.ink;
  static const inkDark = Palette.inkDark;
  static const muted = Palette.muted;
  static const mutedDark = Palette.mutedDark;
  static const line = Palette.paperLine;
  static const lineDark = Palette.nightLine;

  /// Parses `#RRGGBB` (as stored in `areas.color`). Falls back to primary.
  static Color fromHex(String? hex) {
    if (hex == null) return teal;
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null || cleaned.length != 6) return teal;
    return Color(0xFF000000 | value);
  }
}
