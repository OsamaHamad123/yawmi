import 'package:flutter/material.dart';

/// 4dp spacing scale + touch-target sizes. Read with `context.ds.space`.
@immutable
class YawmiSpacing extends ThemeExtension<YawmiSpacing> {
  const YawmiSpacing({
    this.x1 = 4,
    this.x2 = 8,
    this.x3 = 12,
    this.x4 = 16,
    this.x5 = 20,
    this.x6 = 24,
    this.x8 = 32,
    this.x10 = 40,
    this.x12 = 48,
    this.screen = 16,
    this.minTouch = 48,
    this.frequentTouch = 56,
  });

  static const standard = YawmiSpacing();

  final double x1, x2, x3, x4, x5, x6, x8, x10, x12;

  /// Horizontal padding of a screen.
  final double screen;

  /// Minimum touch target (WCAG / Material).
  final double minTouch;

  /// Touch target for actions used many times a day (prayers, steppers).
  final double frequentTouch;

  /// `EdgeInsetsDirectional` for screen content (RTL-safe).
  EdgeInsetsDirectional get screenPadding =>
      EdgeInsetsDirectional.symmetric(horizontal: screen, vertical: x4);

  @override
  YawmiSpacing copyWith({double? screen, double? minTouch}) => YawmiSpacing(
    x1: x1,
    x2: x2,
    x3: x3,
    x4: x4,
    x5: x5,
    x6: x6,
    x8: x8,
    x10: x10,
    x12: x12,
    screen: screen ?? this.screen,
    minTouch: minTouch ?? this.minTouch,
    frequentTouch: frequentTouch,
  );

  // Spacing does not animate between themes.
  @override
  YawmiSpacing lerp(YawmiSpacing? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
