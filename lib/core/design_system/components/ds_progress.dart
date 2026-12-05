import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/digits.dart';
import '../tokens/tokens.dart';
import 'ds_motion.dart';

String _percent(double v) => arNum('${(v * 100).round()}%');

/// Circular progress (week "X/Y done", day dial). Fills from 12 o'clock,
/// clockwise in LTR and counter-clockwise in RTL (fills "from the right").
/// Animates between values with the slow token (reduced-motion aware).
class DsProgressRing extends StatelessWidget {
  const DsProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.strokeWidth = 8,
    this.color,
    this.trackColor,
    this.child,
    this.semanticLabel,
    this.semanticValue,
  });

  /// 0..1 (clamped).
  final double value;
  final double size;
  final double strokeWidth;

  /// Defaults to primary. Use an area color for area progress.
  final Color? color;
  final Color? trackColor;

  /// Centered content (e.g. "٣/٥").
  final Widget? child;
  final String? semanticLabel;

  /// TalkBack value; defaults to the percentage ("٤٠٪").
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    final v = value.clamp(0.0, 1.0);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      label: semanticLabel,
      value: semanticValue ?? _percent(v),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: v),
        duration: context.motionSlow,
        curve: context.ds.motion.enter,
        builder: (context, t, child) => CustomPaint(
          painter: _RingPainter(
            progress: t,
            color: color ?? c.primary,
            track: trackColor ?? c.surface2,
            stroke: strokeWidth,
            rtl: rtl,
          ),
          child: child,
        ),
        child: SizedBox.square(
          dimension: size,
          child: child == null
              ? null
              : Center(child: ExcludeSemantics(child: child)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
    required this.rtl,
  });

  final double progress;
  final Color color, track;
  final double stroke;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (progress <= 0) return;
    final sweep = math.pi * 2 * progress * (rtl ? -1 : 1);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke ||
      old.rtl != rtl;
}

/// Linear progress that fills from the start edge (right in Arabic).
class DsProgressBar extends StatelessWidget {
  const DsProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.trackColor,
    this.semanticLabel,
    this.semanticValue,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;
  final String? semanticLabel;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final v = value.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(ds.radii.pill);
    return Semantics(
      label: semanticLabel,
      value: semanticValue ?? _percent(v),
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          height: height,
          child: ColoredBox(
            color: trackColor ?? ds.colors.surface2,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: v),
              duration: context.motionSlow,
              curve: ds.motion.enter,
              builder: (context, t, _) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: t,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color ?? ds.colors.primary,
                      borderRadius: radius,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
