import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/stats_calculator.dart';

/// Sleep (coral) and wake (teal) times per day. y = hour of day; sleep after
/// midnight is stored as 24+ so 01:00 plots above 23:00 instead of dropping
/// to the bottom of the chart.
class SleepChart extends StatelessWidget {
  const SleepChart({super.key, required this.points});

  final List<SleepPoint> points;

  static String _clock(double hours) {
    final total = (hours * 60).round();
    final h = (total ~/ 60) % 24;
    final m = total % 60;
    return arNum('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final values = [
      for (final p in points) ...[?p.sleep, ?p.wake],
    ];

    return SectionCard(
      title: StatsStrings.sleepChart,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Legend(color: scheme.secondary, label: StatsStrings.sleepLegend),
          const SizedBox(width: 10),
          _Legend(color: scheme.primary, label: StatsStrings.wakeLegend),
        ],
      ),
      child: values.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                StatsStrings.noSleepData,
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          // Time flows left→right on a chart even in an Arabic UI (like a
          // clock or a ruler), so the chart itself is forced LTR.
          : Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(height: 220, child: LineChart(_data(theme, values))),
            ),
    );
  }

  LineChartData _data(ThemeData theme, List<double> values) {
    final scheme = theme.colorScheme;
    final minY = (values.reduce(math.min) - 1).floorToDouble();
    final maxY = (values.reduce(math.max) + 1).ceilToDouble();
    final labelStyle = theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
    final showDots = points.length <= 7;

    LineChartBarData line(double? Function(SleepPoint) pick, Color color) => LineChartBarData(
          spots: [
            for (final p in points)
              pick(p) == null ? FlSpot.nullSpot : FlSpot(p.index.toDouble(), pick(p)!),
          ],
          color: color,
          barWidth: 3,
          dotData: FlDotData(show: showDots),
        );

    return LineChartData(
      minX: 0,
      maxX: math.max(1, points.length - 1).toDouble(),
      minY: minY,
      maxY: maxY,
      lineBarsData: [
        line((p) => p.sleep, scheme.secondary),
        line((p) => p.wake, scheme.primary),
      ],
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: 2,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: scheme.outlineVariant, strokeWidth: 0.6),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => scheme.inverseSurface,
          getTooltipItems: (spots) => [
            for (final s in spots)
              LineTooltipItem(
                _clock(s.y),
                TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            interval: 2,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              child: Text(_clock(value), style: labelStyle),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            interval: points.length <= 7 ? 1 : 5,
            getTitlesWidget: (value, meta) {
              final i = value.round();
              if (i < 0 || i >= points.length || value != i.toDouble()) {
                return const SizedBox.shrink();
              }
              final d = points[i].date;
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
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      );
}
