import 'package:flutter/painting.dart';

/// Primitive colors of the Daab identity ("night to Fajr").
///
/// Source of truth: `docs/redesign/04-brand.md` §4. Screens never use these
/// directly; they read the semantic tokens in `YawmiColors` (via `context.ds`).
/// A future re-brand changes only this file.
abstract final class Palette {
  // Light.
  static const paper = Color(0xFFF6F4EF); // bg
  static const white = Color(0xFFFFFFFF); // surface
  static const paper2 = Color(0xFFEEEBE3); // surface-2: fields, tracks
  static const paperLine = Color(0xFFE2DED4); // hairlines on paper
  static const paperOutline = Color(0xFFC9C4B8); // stronger borders
  static const paperOutlineStrong = Color(0xFF878275); // >= 3:1 on paper
  static const ink = Color(0xFF14171F);
  static const muted = Color(0xFF5B6172);
  static const indigo = Color(0xFF3B3F9E); // primary / Layl
  static const indigoDeep = Color(0xFF2C2F7E); // icon bg, splash
  static const indigoSoft = Color(0xFFE6E7F5); // selected chips, nav
  static const amber = Color(0xFFE9A23B); // accent / Fajr: "now" only
  static const amberDeep = Color(0xFFA86F12); // accent strokes/dots: >= 3:1 on paper
  static const green = Color(0xFF1D7A50);
  static const orange = Color(0xFFA35F00);
  static const red = Color(0xFFC0392B);

  // Dark.
  static const night = Color(0xFF0F1117); // bg
  static const nightSurface = Color(0xFF171A23);
  static const nightSurface2 = Color(0xFF20242F);
  static const nightLine = Color(0xFF2A2F3B);
  static const nightOutline = Color(0xFF454B5A);
  static const nightOutlineStrong = Color(0xFF737A8C); // >= 3:1 on night
  static const inkDark = Color(0xFFECEEF3);
  static const mutedDark = Color(0xFFA2A8B7);
  static const indigoLight = Color(0xFFA9ADFF);
  static const indigoNightSoft = Color(0xFF282C4F);
  static const amberDark = Color(0xFFF2B65A);
  static const greenDark = Color(0xFF5CCB94);
  static const orangeDark = Color(0xFFF5853F); // warning: not the accent amber
  static const redDark = Color(0xFFFF8A7E);

  // Life areas (same value in both modes, >= 3:1 on #FFFFFF and #171A23).
  static const areaReligion = Color(0xFF2A9D6F);
  static const areaHealth = Color(0xFF1C98B5);
  static const areaMoney = Color(0xFFB07D10);
  static const areaDiscipline = Color(0xFF6C63E0);
  static const areaBusiness = Color(0xFFD2652A);
  static const areaEnglish = Color(0xFF3A82E8);
  static const areaTech = Color(0xFF8E5AD6);
  static const areaPersonality = Color(0xFFD6537F);
  static const areaNetwork = Color(0xFF66942B);
  static const areaContent = Color(0xFFE04B4B);

  /// Keyed by `areas.id` in Supabase, in program order (01..10).
  static const areas = <String, Color>{
    'religion': areaReligion,
    'health': areaHealth,
    'money': areaMoney,
    'discipline': areaDiscipline,
    'business': areaBusiness,
    'english': areaEnglish,
    'tech': areaTech,
    'personality': areaPersonality,
    'network': areaNetwork,
    'content': areaContent,
  };
}
