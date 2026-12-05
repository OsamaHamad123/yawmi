import 'package:flutter/material.dart';

/// Motion tokens (brand spec §8): calm, short, meaningful.
/// Read with `context.ds.motion`.
@immutable
class YawmiMotion extends ThemeExtension<YawmiMotion> {
  const YawmiMotion({
    this.fast = const Duration(milliseconds: 120),
    this.base = const Duration(milliseconds: 200),
    this.slow = const Duration(milliseconds: 320),
    this.pulse = const Duration(milliseconds: 240),
    this.enter = Curves.easeOutCubic,
    this.exit = Curves.easeInCubic,
    this.emphasized = Curves.easeInOutCubicEmphasized,
  });

  static const standard = YawmiMotion();

  /// Press / toggle.
  final Duration fast;

  /// State change, element appearing.
  final Duration base;

  /// Screen transition, bottom sheet.
  final Duration slow;

  /// Signature "Fajr dot" pulse and prayer-arc fill.
  final Duration pulse;

  final Curve enter, exit, emphasized;

  /// [d] adjusted for "reduce motion": every animation becomes a quick fade
  /// (at most [fast]) when the OS asks to disable animations.
  Duration resolve(BuildContext context, Duration d) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduce) return d;
    return d < fast ? d : fast;
  }

  @override
  YawmiMotion copyWith({Duration? fast, Duration? base, Duration? slow}) =>
      YawmiMotion(
        fast: fast ?? this.fast,
        base: base ?? this.base,
        slow: slow ?? this.slow,
        pulse: pulse,
        enter: enter,
        exit: exit,
        emphasized: emphasized,
      );

  @override
  YawmiMotion lerp(YawmiMotion? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
