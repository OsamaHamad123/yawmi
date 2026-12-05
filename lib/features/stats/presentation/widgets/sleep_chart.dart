import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/stats_calculator.dart';

/// Sleep and wake times per day. y = hour of day; sleep after midnight is
/// stored as 24+ so 01:00 plots above 23:00 instead of dropping to the
/// bottom.
///
/// RTL time axis (UX §8.3): oldest day on the right, newest on the left,
/// values on the right edge. fl_chart doesn't mirror itself, so the chart
/// is drawn LTR with x flipped (x = n-1-index) and the axis on the right.
class SleepChart extends StatelessWidget {
  const SleepChart({super.key, required this.points});

  final List<SleepPoint> points;

  static String clock(double hours) {
    final total = (hours * 60).round();
    final h = (total ~/ 60) % 24;
    final m = total % 60;
    return arNum('$h:${m.toString().padLeft(2, '0')}');
  }

  static double? _avg(Iterable<double?> xs) {
    final v = xs.whereType<double>().toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final sleepColor = c.primary;
    final wakeColor = c.area('health');
    final values = [
      for (final p in points) ...[?p.sleep, ?p.wake],
    ];
    if (values.isEmpty) {
      return DsCard(
        title: StatsStrings.sleepChart,
        child: Text(StatsStrings.noSleepData, style: ds.type.body.copyWith(color: c.inkMuted)),
      );
    }
    final avgSleep = _avg(points.map((p) => p.sleep));
    final avgWake = _avg(points.map((p) => p.wake));
    final summary = StatsStrings.sleepSummary(
      avgSleep == null ? '—' : clock(avgSleep),
      avgWake == null ? '—' : clock(avgWake),
    );
    return DsCard(
      title: StatsStrings.sleepChart,
      semanticLabel: '${StatsStrings.sleepChart}. $summary',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(summary, style: ds.type.body),
          SizedBox(height: ds.space.x2),
          Row(
            children: [
              _Legend(color: sleepColor, label: StatsStrings.sleepLegend),
              SizedBox(width: ds.space.x4),
              _Legend(color: wakeColor, label: StatsStrings.wakeLegend),
            ],
          ),
          SizedBox(height: ds.space.x3),
          ExcludeSemantics(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                height: 200,
                child: LineChart(_data(context, values, sleepColor, wakeColor)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  LineChartData _data(BuildContext context, List<double> values, Color sleep, Color wake) {
    final ds = context.ds;
    final c = ds.colors;
    final n = points.length;
    double x(SleepPoint p) => (n - 1 - p.index).toDouble();
    final minY = (values.reduce(math.min) - 1).floorToDouble();
    final maxY = (values.reduce(math.max) + 1).ceilToDouble();
    final labelStyle = ds.type.caption.copyWith(color: c.inkMuted);
    final showDots = n <= 7;

    LineChartBarData line(double? Function(SleepPoint) pick, Color color) => LineChartBarData(
          spots: [
            for (final p in points.reversed)
              pick(p) == null ? FlSpot.nullSpot : FlSpot(x(p), pick(p)!),
          ],
          color: color,
          barWidth: 3,
          dotData: FlDotData(show: showDots),
        );

    return LineChartData(
      minX: 0,
      maxX: math.max(1, n - 1).toDouble(),
      minY: minY,
      maxY: maxY,
      lineBarsData: [line((p) => p.sleep, sleep), line((p) => p.wake, wake)],
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: 2,
        getDrawingHorizontalLine: (_) => FlLine(color: c.line, strokeWidth: 1),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => c.ink,
          getTooltipItems: (spots) => [
            for (final s in spots)
              LineTooltipItem(clock(s.y), ds.type.label.copyWith(color: c.surface)),
          ],
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        leftTitles: const AxisTitles(),
        rightTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            interval: 2,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              child: Text(clock(value), style: labelStyle),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            interval: n <= 7 ? 1 : 5,
            getTitlesWidget: (value, meta) {
              final xi = value.round();
              if (xi < 0 || xi >= n || value != xi.toDouble()) return const SizedBox.shrink();
              final d = points[n - 1 - xi].date;
              return SideTitleWidget(
                meta: meta,
                child: Text(arNum('${d.day}/${d.month}'), style: labelStyle),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: ds.space.x1),
        Text(label, style: ds.type.label),
      ],
    );
  }
}
