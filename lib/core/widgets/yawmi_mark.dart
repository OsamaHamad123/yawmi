import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Yawmi mark: a sun over a horizon line.
/// [sunHeight] 0..1 moves the sun up (time of day), same idea as the prayer row.
class YawmiMark extends StatelessWidget {
  const YawmiMark({super.key, this.size = 40, this.sunHeight = 0.5});

  final double size;
  final double sunHeight;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(
        sun: dark ? AppColors.coralDark : AppColors.coral,
        horizon: dark ? AppColors.tealDark : AppColors.teal,
        sunHeight: sunHeight.clamp(0, 1).toDouble(),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.sun, required this.horizon, required this.sunHeight});

  final Color sun;
  final Color horizon;
  final double sunHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final horizonY = w * 0.68;
    final r = w * 0.2;
    final cy = horizonY - r * 0.4 - sunHeight * (horizonY - r * 1.4);
    canvas
      ..drawCircle(Offset(w / 2, cy), r, Paint()..color = sun)
      ..drawLine(
        Offset(w * 0.08, horizonY),
        Offset(w * 0.92, horizonY),
        Paint()
          ..color = horizon
          ..strokeWidth = w * 0.09
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.sun != sun || old.horizon != horizon || old.sunHeight != sunHeight;
}
