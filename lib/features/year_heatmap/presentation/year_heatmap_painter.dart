import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../domain/year_heatmap.dart';

/// Colors of the grid, resolved from design-system tokens by the card (so
/// light / dark both work and the painter stays token-free).
class HeatmapPalette {
  const HeatmapPalette({
    required this.empty,
    required this.levels,
    required this.futureStroke,
    required this.today,
  });

  /// Past day with nothing logged.
  final Color empty;

  /// Index 0..4 = [HeatCell.level].
  final List<Color> levels;
  final Color futureStroke;

  /// Outline of today's square (the accent means "now").
  final Color today;
}

/// Geometry shared by the painter and the tap handler.
class HeatmapGeometry {
  const HeatmapGeometry({
    required this.cell,
    required this.gap,
    required this.labelHeight,
    required this.textDirection,
  });

  final double cell;
  final double gap;
  final double labelHeight;
  final TextDirection textDirection;

  double get step => cell + gap;

  Size get size => Size(HeatmapYear.weeks * step - gap, labelHeight + 7 * step - gap);

  /// Left edge of [column]; column 0 sits at the start side (right in RTL).
  double columnX(int column) =>
      textDirection == TextDirection.rtl ? size.width - (column + 1) * step + gap : column * step;

  /// (column, row) under [p], or null between squares / outside.
  (int, int)? hit(Offset p) {
    final y = p.dy - labelHeight;
    if (y < 0) return null;
    final row = y ~/ step;
    final logicalX = textDirection == TextDirection.rtl ? size.width - p.dx : p.dx;
    if (logicalX < 0) return null;
    final column = logicalX ~/ step;
    if (row > 6 || column >= HeatmapYear.weeks) return null;
    return (column, row);
  }
}

/// One pass over ≤ 364 rounded squares + a dozen month labels: cheap
/// enough to repaint on every cache change, no package needed.
class YearHeatmapPainter extends CustomPainter {
  YearHeatmapPainter({
    required this.year,
    required this.geometry,
    required this.palette,
    required this.labelStyle,
    required this.monthName,
    this.weekLabel,
    this.selected,
  });

  final HeatmapYear year;
  final HeatmapGeometry geometry;
  final HeatmapPalette palette;
  final TextStyle labelStyle;
  final String Function(int month) monthName;

  /// TalkBack label of a week column; null = no per-week semantics.
  final String Function(int column)? weekLabel;
  final DateTime? selected;

  /// One read-only node per week column, so TalkBack can swipe through
  /// the year week by week (the paint itself is invisible to it). Picking
  /// a week is done with the week row's buttons, which are big enough to
  /// tap, so these nodes carry no tap action.
  @override
  SemanticsBuilderCallback? get semanticsBuilder {
    final label = weekLabel;
    if (label == null) return null;
    return (size) {
      final g = geometry;
      return [
        for (var c = 0; c < HeatmapYear.weeks; c++)
          CustomPainterSemantics(
            key: ValueKey<int>(c),
            rect: Rect.fromLTWH(g.columnX(c), g.labelHeight, g.cell, 7 * g.step - g.gap),
            properties: SemanticsProperties(label: label(c), textDirection: g.textDirection),
          ),
      ];
    };
  }

  @override
  bool shouldRebuildSemantics(YearHeatmapPainter oldDelegate) =>
      oldDelegate.year != year || oldDelegate.geometry.textDirection != geometry.textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final radius = Radius.circular(g.cell / 4);
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final MapEntry(key: column, value: month) in year.monthLabels.entries) {
      final tp = TextPainter(
        text: TextSpan(text: monthName(month), style: labelStyle),
        textDirection: g.textDirection,
        maxLines: 1,
      )..layout();
      // Aligned to the column's start edge.
      final x = g.textDirection == TextDirection.rtl
          ? g.columnX(column) + g.cell - tp.width
          : g.columnX(column);
      tp.paint(canvas, Offset(x, (g.labelHeight - tp.height) / 2));
    }

    for (var c = 0; c < HeatmapYear.weeks; c++) {
      final x = g.columnX(c);
      for (var r = 0; r < 7; r++) {
        final cell = year.cells[c * 7 + r];
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, g.labelHeight + r * g.step, g.cell, g.cell),
          radius,
        );
        if (cell.future) {
          canvas.drawRRect(rect.deflate(0.5), stroke..color = palette.futureStroke);
          continue;
        }
        fill.color = cell.level == null ? palette.empty : palette.levels[cell.level!];
        canvas.drawRRect(rect, fill);
        final isToday = cell.date == year.today;
        if (isToday || cell.date == selected) {
          canvas.drawRRect(
            rect.inflate(1),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = isToday ? palette.today : palette.levels.last,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(YearHeatmapPainter old) =>
      old.year != year ||
      old.selected != selected ||
      old.palette != palette ||
      old.labelStyle != labelStyle ||
      old.geometry.textDirection != geometry.textDirection;
}
