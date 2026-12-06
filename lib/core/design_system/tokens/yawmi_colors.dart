import 'package:flutter/material.dart';

import 'palette.dart';

/// Semantic color tokens. Read them with `context.ds.colors`.
///
/// Rules from the brand spec: [accent] means "now / today" only and is never
/// text on a light background; [error] is for technical errors, never for a
/// missed prayer; area names are written in [ink], the area color is for dots,
/// bars and icons.
@immutable
class YawmiColors extends ThemeExtension<YawmiColors> {
  const YawmiColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.outline,
    required this.outlineStrong,
    required this.ink,
    required this.inkMuted,
    required this.primary,
    required this.onPrimary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.accent,
    required this.accentStroke,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.error,
    required this.onError,
    required this.areas,
  });

  static const light = YawmiColors(
    bg: Palette.paper,
    surface: Palette.white,
    surface2: Palette.paper2,
    line: Palette.paperLine,
    outline: Palette.paperOutline,
    outlineStrong: Palette.paperOutlineStrong,
    ink: Palette.ink,
    inkMuted: Palette.muted,
    primary: Palette.indigo,
    onPrimary: Palette.white,
    primaryDeep: Palette.indigoDeep,
    primarySoft: Palette.indigoSoft,
    accent: Palette.amber,
    accentStroke: Palette.amberDeep,
    onAccent: Palette.ink,
    success: Palette.green,
    warning: Palette.orange,
    error: Palette.red,
    onError: Palette.white,
    areas: Palette.areas,
  );

  static const dark = YawmiColors(
    bg: Palette.night,
    surface: Palette.nightSurface,
    surface2: Palette.nightSurface2,
    line: Palette.nightLine,
    outline: Palette.nightOutline,
    outlineStrong: Palette.nightOutlineStrong,
    ink: Palette.inkDark,
    inkMuted: Palette.mutedDark,
    primary: Palette.indigoLight,
    onPrimary: Palette.ink,
    primaryDeep: Palette.indigoDeep,
    primarySoft: Palette.indigoNightSoft,
    accent: Palette.amberDark,
    accentStroke: Palette.amberDark,
    onAccent: Palette.ink,
    success: Palette.greenDark,
    // Same as the accent in dark mode: always pair it with an icon + text.
    warning: Palette.orangeDark,
    error: Palette.redDark,
    onError: Palette.ink,
    areas: Palette.areas,
  );

  /// Screen background ("paper").
  final Color bg;

  /// Cards.
  final Color surface;

  /// Fields, inactive states, progress tracks, the "−" / delete buttons.
  final Color surface2;

  /// Hairlines and dividers.
  final Color line;

  /// Stronger borders (outlined buttons, focused-less inputs).
  final Color outline;

  /// Borders that carry meaning (an upcoming prayer, a future step):
  /// >= 3:1 on [bg] and [surface] (WCAG 1.4.11), unlike [outline].
  final Color outlineStrong;

  final Color ink;
  final Color inkMuted;
  final Color primary;
  final Color onPrimary;

  /// App-icon / splash indigo.
  final Color primaryDeep;

  /// Low-emphasis primary fill (selected chip, nav indicator).
  final Color primarySoft;

  /// Fajr amber: "now / today" only.
  final Color accent;

  /// The accent as a thin stroke or small dot ("now" marker): bright amber
  /// is only 2:1 on paper, so light mode uses a deeper amber here. Fills
  /// keep [accent].
  final Color accentStroke;
  final Color onAccent;
  final Color success;
  final Color warning;
  final Color error;
  final Color onError;

  /// Life-area colors keyed by `areas.id`.
  final Map<String, Color> areas;

  /// A logged / done prayer.
  Color get prayerDone => primary;

  /// The current / next prayer (its border and dot).
  Color get prayerNext => accentStroke;

  /// A prayer not logged yet.
  Color get prayerPending => surface2;

  /// Color of the life area [id] (e.g. `religion`); [primary] if unknown.
  Color area(String? id) => areas[id] ?? primary;

  /// 12% tint of an area color, for badge backgrounds.
  Color areaSoft(String? id) => area(id).withValues(alpha: 0.12);

  @override
  YawmiColors copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? line,
    Color? outline,
    Color? outlineStrong,
    Color? ink,
    Color? inkMuted,
    Color? primary,
    Color? onPrimary,
    Color? primaryDeep,
    Color? primarySoft,
    Color? accent,
    Color? accentStroke,
    Color? onAccent,
    Color? success,
    Color? warning,
    Color? error,
    Color? onError,
    Map<String, Color>? areas,
  }) {
    return YawmiColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      line: line ?? this.line,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDeep: primaryDeep ?? this.primaryDeep,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      accentStroke: accentStroke ?? this.accentStroke,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      areas: areas ?? this.areas,
    );
  }

  @override
  YawmiColors lerp(YawmiColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return YawmiColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      line: l(line, other.line),
      outline: l(outline, other.outline),
      outlineStrong: l(outlineStrong, other.outlineStrong),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primaryDeep: l(primaryDeep, other.primaryDeep),
      primarySoft: l(primarySoft, other.primarySoft),
      accent: l(accent, other.accent),
      accentStroke: l(accentStroke, other.accentStroke),
      onAccent: l(onAccent, other.onAccent),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      onError: l(onError, other.onError),
      areas: {for (final e in areas.entries) e.key: l(e.value, other.areas[e.key] ?? e.value)},
    );
  }
}
