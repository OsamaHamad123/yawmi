import 'package:flutter/material.dart';

/// The two brand families (brand spec §5).
///
/// Both are bundled assets (`assets/fonts/`, declared under `flutter: fonts:`
/// in pubspec.yaml), so they work offline from the first launch. Bundled
/// weights: Alexandria 500/600/700, Plex 400/500/600; other weights fall back
/// to the nearest one. Widget tests don't load app fonts, so there these
/// names resolve to the test font (goldens stay stable).
abstract final class YawmiFonts {
  static const display = 'Alexandria';
  static const ui = 'IBM Plex Sans Arabic';

  /// [style] in Alexandria (headings, big numbers).
  static TextStyle displayStyle(TextStyle style) =>
      style.copyWith(fontFamily: display);

  /// [style] in IBM Plex Sans Arabic (all UI text).
  static TextStyle uiStyle(TextStyle style) => style.copyWith(fontFamily: ui);
}

/// Type scale (brand spec §5), tuned for Arabic: generous line height, no
/// letter-spacing, no italics. Read with `context.ds.type`.
///
/// Numeric styles ([numeralXl], [numeric]) use tabular figures so counters
/// and clocks don't jitter when a digit changes.
@immutable
class YawmiType extends ThemeExtension<YawmiType> {
  const YawmiType({
    required this.numeralXl,
    required this.display,
    required this.headline,
    required this.title,
    required this.bodyL,
    required this.body,
    required this.label,
    required this.caption,
  });

  /// Builds the scale in [ink].
  factory YawmiType.build({required Color ink}) {
    TextStyle d(double size, FontWeight w, double h) => YawmiFonts.displayStyle(
      TextStyle(fontSize: size, fontWeight: w, height: h, color: ink),
    );
    TextStyle u(double size, FontWeight w, double h) => YawmiFonts.uiStyle(
      TextStyle(fontSize: size, fontWeight: w, height: h, color: ink),
    );
    return YawmiType(
      numeralXl: tabular(d(40, FontWeight.w600, 1.1)),
      display: d(30, FontWeight.w700, 1.3),
      headline: d(22, FontWeight.w700, 1.35),
      title: u(18, FontWeight.w600, 1.45),
      bodyL: u(16, FontWeight.w400, 1.65),
      body: u(14, FontWeight.w400, 1.65),
      label: u(13, FontWeight.w600, 1.4),
      caption: u(12, FontWeight.w500, 1.4),
    );
  }

  static const _tnum = [FontFeature.tabularFigures()];

  /// [style] with tabular (fixed-width) figures. Harmless if the font lacks
  /// the `tnum` feature.
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: _tnum);

  /// Page counter, amount, clock. Alexandria 40/600.
  final TextStyle numeralXl;

  /// Main screen title (the date). Alexandria 30/700.
  final TextStyle display;

  /// Big section titles. Alexandria 22/700.
  final TextStyle headline;

  /// Card titles. Plex 18/600.
  final TextStyle title;

  /// Main text, list items. Plex 16/400.
  final TextStyle bodyL;

  /// Descriptions. Plex 14/400.
  final TextStyle body;

  /// Buttons, badges, prayer names. Plex 13/600.
  final TextStyle label;

  /// Times, "٠ من ٣٩". Plex 12/500.
  final TextStyle caption;

  /// [style] (default [body]) with tabular figures, for inline numbers.
  TextStyle numeric([TextStyle? style]) => tabular(style ?? body);

  @override
  YawmiType copyWith({
    TextStyle? numeralXl,
    TextStyle? display,
    TextStyle? headline,
    TextStyle? title,
    TextStyle? bodyL,
    TextStyle? body,
    TextStyle? label,
    TextStyle? caption,
  }) => YawmiType(
    numeralXl: numeralXl ?? this.numeralXl,
    display: display ?? this.display,
    headline: headline ?? this.headline,
    title: title ?? this.title,
    bodyL: bodyL ?? this.bodyL,
    body: body ?? this.body,
    label: label ?? this.label,
    caption: caption ?? this.caption,
  );

  @override
  YawmiType lerp(YawmiType? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return YawmiType(
      numeralXl: l(numeralXl, other.numeralXl),
      display: l(display, other.display),
      headline: l(headline, other.headline),
      title: l(title, other.title),
      bodyL: l(bodyL, other.bodyL),
      body: l(body, other.body),
      label: l(label, other.label),
      caption: l(caption, other.caption),
    );
  }
}
