import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../roadmap_state.dart';

/// The 10 areas without a wall of zeros: active areas first with *this
/// week's* progress, then the later ones folded under one
/// "بتبدأ بعدين (٦)" row. Used by the Roadmap page and the Progress tab.
class AreasOverview extends StatefulWidget {
  const AreasOverview({
    super.key,
    required this.state,
    required this.onOpenArea,
    this.initiallyShowLater = false,
  });

  final RoadmapState state;
  final ValueChanged<String> onOpenArea;
  final bool initiallyShowLater;

  @override
  State<AreasOverview> createState() => _AreasOverviewState();
}

class _AreasOverviewState extends State<AreasOverview> {
  late bool _showLater = widget.initiallyShowLater;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final active = widget.state.activeSummaries;
    final later = widget.state.laterSummaries;
    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in active)
            _ActiveAreaRow(
              key: ValueKey('active-${s.area.id}'),
              summary: s,
              onTap: () => widget.onOpenArea(s.area.id),
            ),
          if (later.isNotEmpty) ...[
            if (active.isNotEmpty) Divider(height: ds.space.x2, color: c.line),
            Semantics(
              expanded: _showLater,
              child: DsListRow(
                title: RoadmapStrings.laterAreas(later.length),
                leadingIcon: DsIcons.hourglass,
                leadingColor: c.inkMuted,
                trailing: DsIcon(
                  _showLater ? DsIcons.caretUp : DsIcons.caretDown,
                  color: c.inkMuted,
                ),
                onTap: () => setState(() => _showLater = !_showLater),
              ),
            ),
            if (_showLater)
              for (final s in later)
                _LaterAreaRow(
                  key: ValueKey('later-${s.area.id}'),
                  summary: s,
                  onTap: () => widget.onOpenArea(s.area.id),
                ),
          ],
        ],
      ),
    );
  }
}

class _AreaDot extends StatelessWidget {
  const _AreaDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: Center(
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    ),
  );
}

class _ActiveAreaRow extends StatelessWidget {
  const _ActiveAreaRow({super.key, required this.summary, required this.onTap});

  final AreaSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = summary;
    // Zero is not news: "٢ بنود هالأسبوع" reads better than "٠ من ٢".
    final subtitle = s.weekTotal == 0
        ? RoadmapStrings.nothingThisWeek
        : s.weekDone == 0
        ? RoadmapStrings.thisWeekItems(s.weekTotal)
        : RoadmapStrings.thisWeekDone(s.weekDone, s.weekTotal);
    return DsListRow(
      title: s.area.nameAr,
      subtitle: subtitle,
      leading: _AreaDot(color: c.area(s.area.id)),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (s.weekDone > 0)
            SizedBox(
              width: 48,
              child: DsProgressBar(
                value: s.weekRatio,
                height: 6,
                color: c.area(s.area.id),
                semanticValue: subtitle,
              ),
            ),
          SizedBox(width: ds.space.x2),
          DsIcon(DsIcons.caretRight, color: c.inkMuted, size: 18),
        ],
      ),
    );
  }
}

class _LaterAreaRow extends StatelessWidget {
  const _LaterAreaRow({super.key, required this.summary, required this.onTap});

  final AreaSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    final s = summary;
    return DsListRow(
      title: s.area.nameAr,
      subtitle: RoadmapStrings.phaseStartsAt(s.area.phaseStart, s.startWeek),
      leading: _AreaDot(color: c.area(s.area.id).withValues(alpha: 0.45)),
      onTap: onTap,
      trailing: DsIcon(DsIcons.caretRight, color: c.inkMuted, size: 18),
    );
  }
}
