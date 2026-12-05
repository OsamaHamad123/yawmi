import 'package:flutter/material.dart';

/// Yawmi palette (see CLAUDE.md → Visual identity).
abstract final class AppColors {
  static const teal = Color(0xFF0F5C55);
  static const tealDark = Color(0xFF3FB3A4);
  static const coral = Color(0xFFD9502F);
  static const coralDark = Color(0xFFF07A5A);
  static const sand = Color(0xFFF4F1EA);
  static const sandDark = Color(0xFF111614);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF1A201E);
  static const ink = Color(0xFF1B1F1D);
  static const inkDark = Color(0xFFECE8DF);
  static const muted = Color(0xFF5E6661);
  static const mutedDark = Color(0xFFA9B0AB);
  static const line = Color(0xFFE6E1D6);
  static const lineDark = Color(0xFF2A322F);

  /// Parses `#RRGGBB` (as stored in `areas.color`). Falls back to teal.
  static Color fromHex(String? hex) {
    if (hex == null) return teal;
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null || cleaned.length != 6) return teal;
    return Color(0xFF000000 | value);
  }
}
