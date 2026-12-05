import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

enum PeriodTiming { past, current, future }

/// One step of the area timeline ("الأسبوع ٣"). The current one opens with
/// an "إنت هون" tag; past ones fold to "x من y"; future ones fold and fade
/// a little (still readable, never locked). A tap toggles.
class PeriodSection extends StatefulWidget {
  const PeriodSection({
    super.key,
    required this.label,
    required this.areaId,
    required this.timing,
    required this.done,
    required this.total,
    required this.children,
  });

  final String label;
  final String areaId;
  final PeriodTiming timing;
  final int done;
  final int total;
  final List<Widget> children;

  @override
  State<PeriodSection> createState() => _PeriodSectionState();
}

class _PeriodSectionState extends State<PeriodSection> {
  late bool _open = widget.timing == PeriodTiming.current;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final current = widget.timing == PeriodTiming.current;
    final future = widget.timing == PeriodTiming.future;
    final allDone = widget.total > 0 && widget.done == widget.total;
    final color = c.area(widget.areaId);

    final header = Semantics(
      button: true,
      expanded: _open,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        borderRadius: ds.radii.chipBorder,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ds.space.minTouch),
          child: Row(
            children: [
              // Timeline node: filled = now / finished, ring = the rest.
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: current || allDone ? color : c.surface,
                  border: Border.all(
                    color: future ? c.outline : color,
                    width: 2,
                  ),
                ),
              ),
              SizedBox(width: ds.space.x3),
              // Title + chip take all the free width, so the counter and the
              // caret sit at the end edge on every row (a Flexible title next
              // to a Spacer split the space and made the carets zig-zag).
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.label,
                        style: ds.type.title.copyWith(
                          color: future ? c.inkMuted : c.ink,
                        ),
                      ),
                    ),
                    if (current) ...[
                      SizedBox(width: ds.space.x2),
                      Container(
                        padding: EdgeInsetsDirectional.symmetric(
                          horizontal: ds.space.x2,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(ds.radii.pill),
                        ),
                        child: Text(
                          RoadmapStrings.currentPeriod,
                          style: ds.type.caption,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!_open && !future && widget.total > 0)
                Text(
                  RoadmapStrings.doneOf(widget.done, widget.total),
                  style: ds.type
                      .numeric(ds.type.caption)
                      .copyWith(color: c.inkMuted),
                ),
              SizedBox(width: ds.space.x1),
              DsIcon(
                _open ? DsIcons.caretUp : DsIcons.caretDown,
                size: 18,
                color: c.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );

    return Opacity(
      opacity: future && !_open ? 0.75 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          // The vertical line on the start side makes the list read as a
          // timeline (right side in Arabic).
          Container(
            margin: const EdgeInsetsDirectional.only(start: 6),
            padding: EdgeInsetsDirectional.only(
              start: ds.space.x4,
              bottom: ds.space.x2,
            ),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: c.line, width: 2),
              ),
            ),
            child: _open
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: widget.children,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
