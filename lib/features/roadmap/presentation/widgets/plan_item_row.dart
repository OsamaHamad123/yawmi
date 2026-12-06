import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/item_status.dart';
import '../../domain/roadmap_item.dart';
import 'status_pill.dart';

/// One plan item as a row (not a card): title + status pill, an optional
/// [footer] (e.g. the computed "٢٨ من ٣٥"), and — on tap — "كيف بالضبط",
/// "علامة الإنجاز" and the time cost. Shared by Week and the area detail.
class PlanItemRow extends StatefulWidget {
  const PlanItemRow({
    super.key,
    required this.item,
    required this.status,
    required this.onCycleStatus,
    this.onJumpStatus,
    this.onMakeMainTask,
    this.footer,
    this.initiallyExpanded = false,
  });

  final RoadmapItem item;
  final ItemStatus status;
  final VoidCallback? onCycleStatus;

  /// Long-press on the pill (see [ItemStatus.jump]).
  final VoidCallback? onJumpStatus;

  /// Long-press on the row: make this item today's / tomorrow's main task.
  final VoidCallback? onMakeMainTask;
  final Widget? footer;
  final bool initiallyExpanded;

  @override
  State<PlanItemRow> createState() => _PlanItemRowState();
}

class _PlanItemRowState extends State<PlanItemRow> {
  late bool _expanded = widget.initiallyExpanded;

  bool get _hasDetails => [
    widget.item.how,
    widget.item.doneCriteria,
    widget.item.extra,
  ].any((s) => s != null && s.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final item = widget.item;
    final done = widget.status == ItemStatus.done;
    return AnimatedSize(
      duration: context.motionFast,
      alignment: AlignmentDirectional.topStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: _hasDetails,
                  expanded: _hasDetails ? _expanded : null,
                  hint: _hasDetails ? RoadmapStrings.showDetails : null,
                  onLongPressHint: widget.onMakeMainTask == null
                      ? null
                      : RitualStrings.makeMainTaskTitle,
                  child: InkWell(
                    onTap: _hasDetails ? () => setState(() => _expanded = !_expanded) : null,
                    onLongPress: widget.onMakeMainTask,
                    borderRadius: ds.radii.chipBorder,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: ds.space.minTouch),
                      child: Padding(
                        padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              planDigits(item.title),
                              maxLines: _expanded ? null : 2,
                              overflow: _expanded ? null : TextOverflow.ellipsis,
                              style: ds.type.bodyL.copyWith(
                                color: done ? c.inkMuted : c.ink,
                                decoration: done ? TextDecoration.lineThrough : null,
                                decorationColor: c.inkMuted,
                              ),
                            ),
                            if (widget.footer != null) ...[
                              SizedBox(height: ds.space.x1),
                              widget.footer!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: ds.space.x2),
              StatusPill(
                status: widget.status,
                onTap: widget.onCycleStatus,
                onLongPress: widget.onJumpStatus,
              ),
            ],
          ),
          if (_expanded) ...[
            _Detail(label: RoadmapStrings.how, text: item.how),
            _Detail(label: RoadmapStrings.doneCriteria, text: item.doneCriteria),
            _Detail(label: RoadmapStrings.extra, text: item.extra),
            SizedBox(height: ds.space.x2),
          ],
        ],
      ),
    );
  }
}

final _digitRun = RegExp(r'\d+');

/// Seed text → Arabic-Indic digits only (titles like "نوم الساعة 1:00").
String planDigits(String s) => s.replaceAllMapped(_digitRun, (m) => arNum(m[0]!));

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.trim().isEmpty) return const SizedBox.shrink();
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.only(top: ds.space.x2, end: ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ds.type.label.copyWith(color: ds.colors.primary)),
          SizedBox(height: ds.space.x1),
          // The seed has Latin digits; convert only the digits (arNum would
          // also turn the English parts' commas into Arabic separators).
          Text(planDigits(text!), style: ds.type.body.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
