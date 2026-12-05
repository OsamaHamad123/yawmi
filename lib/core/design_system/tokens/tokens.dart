import 'package:flutter/material.dart';

import 'yawmi_colors.dart';
import 'yawmi_elevation.dart';
import 'yawmi_motion.dart';
import 'yawmi_radii.dart';
import 'yawmi_spacing.dart';
import 'yawmi_type.dart';

export 'palette.dart';
export 'yawmi_colors.dart';
export 'yawmi_elevation.dart';
export 'yawmi_motion.dart';
export 'yawmi_radii.dart';
export 'yawmi_spacing.dart';
export 'yawmi_type.dart';

/// All design tokens of the current theme, in one object.
///
/// ```dart
/// final ds = context.ds;
/// Container(
///   padding: EdgeInsetsDirectional.all(ds.space.x4),
///   decoration: BoxDecoration(
///     color: ds.colors.surface,
///     borderRadius: ds.radii.cardBorder,
///   ),
///   child: Text('٣', style: ds.type.numeralXl),
/// );
/// ```
@immutable
class YawmiTokens {
  const YawmiTokens({
    required this.colors,
    required this.space,
    required this.radii,
    required this.type,
    required this.elevation,
    required this.motion,
  });

  /// Tokens of [theme]. Missing extensions (e.g. a bare `MaterialApp` in a
  /// widget test) fall back to the defaults for the theme's brightness, so
  /// components never crash on `null`.
  factory YawmiTokens.of(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    return YawmiTokens(
      colors:
          theme.extension<YawmiColors>() ??
          (dark ? YawmiColors.dark : YawmiColors.light),
      space: theme.extension<YawmiSpacing>() ?? YawmiSpacing.standard,
      radii: theme.extension<YawmiRadii>() ?? YawmiRadii.standard,
      type:
          theme.extension<YawmiType>() ??
          YawmiType.build(
            ink: dark ? YawmiColors.dark.ink : YawmiColors.light.ink,
            google: false,
          ),
      elevation:
          theme.extension<YawmiElevation>() ??
          (dark ? YawmiElevation.dark : YawmiElevation.light),
      motion: theme.extension<YawmiMotion>() ?? YawmiMotion.standard,
    );
  }

  final YawmiColors colors;
  final YawmiSpacing space;
  final YawmiRadii radii;
  final YawmiType type;
  final YawmiElevation elevation;
  final YawmiMotion motion;
}

extension YawmiTokensX on BuildContext {
  /// Design tokens of the nearest [Theme]. Screens and components read
  /// colors, spacing, radii, type, elevation and motion only from here.
  YawmiTokens get ds => YawmiTokens.of(Theme.of(this));
}
