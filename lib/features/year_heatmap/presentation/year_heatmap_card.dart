import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/year_heatmap.dart';
import 'year_heatmap_cubit.dart';
import 'year_heatmap_painter.dart';

/// M3 on Stats: the program year, one square per day (darker = more of
/// the daily core done). Scrolls sideways; opens on the weeks around
/// today. Tap a day for a one-line summary.
class YearHeatmapCard extends StatelessWidget {
  const YearHeatmapCard({super.key, this.cubit});

  /// Injectable for widget tests.
  final YearHeatmapCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider<YearHeatmapCubit>(
    create: (_) => (cubit ?? sl<YearHeatmapCubit>())..load(),
    child: BlocBuilder<YearHeatmapCubit, YearHeatmapState>(
      builder: (context, state) {
        final year = state.year;
        if (year == null) return const SizedBox.shrink();
        return YearHeatmapView(
          year: year,
          selected: state.selectedCell,
          onSelect: context.read<YearHeatmapCubit>().select,
        );
      },
    ),
  );
}

class YearHeatmapView extends StatelessWidget {
  const YearHeatmapView({super.key, required this.year, required this.onSelect, this.selected});

  final HeatmapYear year;
  final HeatCell? selected;
  final ValueChanged<DateTime> onSelect;

  static const cell = 16.0;
  static const gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final palette = HeatmapPalette(
      empty: ds.colors.surface2,
      levels: [
        ds.colors.line,
        ds.colors.primary.withValues(alpha: 0.3),
        ds.colors.primary.withValues(alpha: 0.5),
        ds.colors.primary.withValues(alpha: 0.75),
        ds.colors.primary,
      ],
      futureStroke: ds.colors.line,
      today: ds.colors.accentStroke,
    );
    final geometry = HeatmapGeometry(
      cell: cell,
      gap: gap,
      labelHeight: ds.space.x6,
      textDirection: Directionality.of(context),
    );
    return DsCard(
      title: InsightsStrings.heatmapTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            InsightsStrings.heatmapHint,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x3),
          LayoutBuilder(
            builder: (context, box) => _Grid(
              year: year,
              geometry: geometry,
              palette: palette,
              viewport: box.maxWidth,
              selected: selected?.date,
              onSelect: onSelect,
            ),
          ),
          SizedBox(height: ds.space.x2),
          _Legend(palette: palette),
          SizedBox(height: ds.space.x2),
          Text(
            selected == null ? InsightsStrings.heatmapTapHint : daySummary(selected!),
            key: const ValueKey('heatmap-summary'),
            style: ds.type.body.copyWith(color: selected == null ? ds.colors.inkMuted : null),
          ),
        ],
      ),
    );
  }
}

/// "الأحد ٦ ديسمبر · الصلاة ٥ من ٥ · القرآن ٣ صفحات · جيم".
String daySummary(HeatCell c) {
  final head = InsightsStrings.heatmapDay(
    WeekStrings.weekday(c.date),
    c.date.day,
    MonthlyReviewStrings.monthName(c.date),
  );
  if (c.future) return '$head · ${InsightsStrings.heatmapFuture}';
  final d = c.log;
  if (d == null) return '$head · ${InsightsStrings.heatmapEmptyDay}';
  return [
    head,
    InsightsStrings.heatmapPrayers(d.prayersDone),
    if (d.quranPages > 0) InsightsStrings.heatmapQuran(d.quranPages),
    if (d.gym) InsightsStrings.heatmapGym,
  ].join(' · ');
}

class _Grid extends StatefulWidget {
  const _Grid({
    required this.year,
    required this.geometry,
    required this.palette,
    required this.viewport,
    required this.onSelect,
    this.selected,
  });

  final HeatmapYear year;
  final HeatmapGeometry geometry;
  final HeatmapPalette palette;
  final double viewport;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    // Offsets count from the start edge in both directions, so this keeps
    // today's week in view (around 3/4 across) in RTL and LTR alike.
    final g = widget.geometry;
    final max = (g.size.width - widget.viewport).clamp(0.0, double.infinity);
    final todayEnd = (widget.year.todayColumn + 1) * g.step;
    _controller = ScrollController(
      initialScrollOffset: (todayEnd - widget.viewport * 0.75).clamp(0.0, max),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final g = widget.geometry;
    return Semantics(
      label: InsightsStrings.heatmapSemantics(widget.year.loggedDays),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: GestureDetector(
          key: const ValueKey('heatmap-grid'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final hit = g.hit(details.localPosition);
            if (hit == null) return;
            final cell = widget.year.cellAt(hit.$1, hit.$2);
            if (cell != null) widget.onSelect(cell.date);
          },
          child: CustomPaint(
            size: g.size,
            painter: YearHeatmapPainter(
              year: widget.year,
              geometry: g,
              palette: widget.palette,
              labelStyle: ds.type.caption.copyWith(color: ds.colors.inkMuted),
              monthName: (m) => MonthlyReviewStrings.months[m - 1],
              selected: widget.selected,
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.palette});

  final HeatmapPalette palette;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final style = ds.type.caption.copyWith(color: ds.colors.inkMuted);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(InsightsStrings.heatmapLess, style: style),
          SizedBox(width: ds.space.x1),
          for (final c in palette.levels)
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x1 / 2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(YearHeatmapView.cell / 4),
                ),
                child: const SizedBox.square(dimension: YearHeatmapView.cell * 0.75),
              ),
            ),
          SizedBox(width: ds.space.x1),
          Text(InsightsStrings.heatmapMore, style: style),
        ],
      ),
    );
  }
}
