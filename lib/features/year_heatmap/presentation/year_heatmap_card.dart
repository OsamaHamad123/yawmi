import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/year_heatmap.dart';
import 'year_heatmap_cubit.dart';
import 'year_heatmap_painter.dart';

/// M3 on Progress: the program year, one square per day (darker = more of
/// the daily core done). Scrolls sideways; opens on the weeks around
/// today.
///
/// Accessibility: the 16dp squares are an overview, too small to tap
/// reliably. Tapping the grid picks a week; the week row under it shows
/// that week's 7 days as 48dp buttons (with prev / next week buttons), and
/// the day summary is a live region. TalkBack also gets one label per week
/// column, and the legend is spoken.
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
        final cubit = context.read<YearHeatmapCubit>();
        return YearHeatmapView(
          year: year,
          selected: state.selectedCell,
          week: state.week,
          onSelect: cubit.select,
          onMoveWeek: cubit.moveWeek,
        );
      },
    ),
  );
}

class YearHeatmapView extends StatelessWidget {
  const YearHeatmapView({
    super.key,
    required this.year,
    required this.week,
    required this.onSelect,
    required this.onMoveWeek,
    this.selected,
  });

  final HeatmapYear year;
  final HeatCell? selected;

  /// Column shown in the week row.
  final int week;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<int> onMoveWeek;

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
          SizedBox(height: ds.space.x3),
          _WeekRow(
            year: year,
            week: week,
            palette: palette,
            selected: selected?.date,
            onSelect: onSelect,
            onMoveWeek: onMoveWeek,
          ),
          SizedBox(height: ds.space.x2),
          // Spoken when it changes, so a tap is answered without moving focus.
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              selected == null ? InsightsStrings.heatmapTapHint : daySummary(selected!),
              key: const ValueKey('heatmap-summary'),
              style: ds.type.body.copyWith(color: selected == null ? ds.colors.inkMuted : null),
            ),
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

/// "أسبوع ٣ · من ٢٠ ديسمبر".
String weekTitle(HeatmapYear year, int column) {
  final first = year.cellAt(column, 0)!.date;
  return InsightsStrings.heatmapWeek(column + 1, first.day, MonthlyReviewStrings.monthName(first));
}

/// TalkBack label of one week column.
String weekSemantics(HeatmapYear year, int column) {
  final cells = [for (var r = 0; r < 7; r++) year.cellAt(column, r)!];
  return InsightsStrings.heatmapWeekSemantics(
    weekTitle(year, column),
    cells.where((c) => c.level != null).length,
    future: cells.first.future,
  );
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

  void _tapAt(Offset local) {
    final hit = widget.geometry.hit(local);
    if (hit == null) return;
    final cell = widget.year.cellAt(hit.$1, hit.$2);
    if (cell != null) widget.onSelect(cell.date);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final g = widget.geometry;
    return Semantics(
      container: true,
      label: InsightsStrings.heatmapSemantics(widget.year.loggedDays),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        // Touch shortcut only: TalkBack picks weeks with the week row.
        child: InkWell(
          key: const ValueKey('heatmap-grid'),
          excludeFromSemantics: true,
          onTap: () {},
          onTapUp: (details) => _tapAt(details.localPosition),
          child: CustomPaint(
            size: g.size,
            painter: YearHeatmapPainter(
              year: widget.year,
              geometry: g,
              palette: widget.palette,
              labelStyle: ds.type.caption.copyWith(color: ds.colors.inkMuted),
              monthName: (m) => MonthlyReviewStrings.months[m - 1],
              weekLabel: (c) => weekSemantics(widget.year, c),
              selected: widget.selected,
            ),
          ),
        ),
      ),
    );
  }
}

/// The picked week, large: prev / next week buttons and 7 day buttons
/// (≥ 48dp), colored like the grid, numbered with the day of the month.
class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.year,
    required this.week,
    required this.palette,
    required this.onSelect,
    required this.onMoveWeek,
    this.selected,
  });

  final HeatmapYear year;
  final int week;
  final HeatmapPalette palette;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<int> onMoveWeek;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // caretLeft/Right mirror in RTL: "previous" points to the start.
            DsIconButton(
              icon: DsIcons.caretLeft,
              semanticLabel: InsightsStrings.heatmapPrevWeek,
              onPressed: week > 0 ? () => onMoveWeek(-1) : null,
            ),
            Expanded(
              child: Text(
                weekTitle(year, week),
                key: const ValueKey('heatmap-week-title'),
                textAlign: TextAlign.center,
                style: ds.type.label,
              ),
            ),
            DsIconButton(
              icon: DsIcons.caretRight,
              semanticLabel: InsightsStrings.heatmapNextWeek,
              onPressed: week < HeatmapYear.weeks - 1 ? () => onMoveWeek(1) : null,
            ),
          ],
        ),
        SizedBox(height: ds.space.x1),
        LayoutBuilder(
          builder: (context, box) {
            // Fits 7 across when there is room; otherwise scrolls rather
            // than shrinking a day below the touch minimum.
            final size = (box.maxWidth / 7).clamp(ds.space.minTouch, ds.space.frequentTouch);
            final row = Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var r = 0; r < 7; r++)
                  _DayButton(
                    cell: year.cellAt(week, r)!,
                    size: size,
                    palette: palette,
                    selected: year.cellAt(week, r)!.date == selected,
                    isToday: year.cellAt(week, r)!.date == year.today,
                    onTap: onSelect,
                  ),
              ],
            );
            return size * 7 <= box.maxWidth
                ? row
                : SingleChildScrollView(scrollDirection: Axis.horizontal, child: row);
          },
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.cell,
    required this.size,
    required this.palette,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final HeatCell cell;
  final double size;
  final HeatmapPalette palette;
  final bool selected;
  final bool isToday;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final level = cell.level;
    final fill = cell.future
        ? ds.colors.surface
        : level == null
        ? palette.empty
        : palette.levels[level];
    // The two darkest steps carry light text; the rest ink.
    final ink = level != null && level >= 3 && !cell.future ? ds.colors.onPrimary : ds.colors.ink;
    final border = selected
        ? Border.all(color: ds.colors.ink, width: 2)
        : isToday
        ? Border.all(color: ds.colors.accentStroke, width: 2)
        : cell.future
        ? Border.all(color: ds.colors.outlineStrong)
        : null;
    return Semantics(
      button: true,
      selected: selected,
      label: daySummary(cell),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsetsDirectional.all(ds.space.x1 / 2),
          child: Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: ds.radii.buttonBorder,
              side: border?.top ?? BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(cell.date),
              child: Center(
                child: Text(
                  arNum(cell.date.day),
                  maxLines: 1,
                  style: ds.type.label.copyWith(color: ink),
                ),
              ),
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
    Widget swatch(Color c) => Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x1 / 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(YearHeatmapView.cell / 4),
        ),
        child: const SizedBox.square(dimension: YearHeatmapView.cell * 0.75),
      ),
    );
    // One spoken sentence instead of 7 unlabeled squares.
    return Semantics(
      container: true,
      label: InsightsStrings.heatmapLegend,
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: ds.space.x1,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              swatch(palette.empty),
              SizedBox(width: ds.space.x1),
              Text(InsightsStrings.heatmapEmpty, style: style),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(InsightsStrings.heatmapLess, style: style),
              SizedBox(width: ds.space.x1),
              for (final c in palette.levels) swatch(c),
              SizedBox(width: ds.space.x1),
              Text(InsightsStrings.heatmapMore, style: style),
            ],
          ),
        ],
      ),
    );
  }
}
