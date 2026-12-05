import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../domain/item_status.dart';
import '../../domain/roadmap_item.dart';
import 'status_chip.dart';

/// Expandable card for one roadmap item: title + status chip; expanded shows
/// "كيف بالضبط", "علامة الإنجاز" and the time cost (`extra`).
class RoadmapItemCard extends StatefulWidget {
  const RoadmapItemCard({
    super.key,
    required this.item,
    required this.status,
    required this.onCycleStatus,
    this.highlighted = false,
  });

  final RoadmapItem item;
  final ItemStatus status;
  final VoidCallback onCycleStatus;

  /// Current week in the roadmap timeline.
  final bool highlighted;

  @override
  State<RoadmapItemCard> createState() => _RoadmapItemCardState();
}

class _RoadmapItemCardState extends State<RoadmapItemCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final done = widget.status == ItemStatus.done;
    final hasDetails = [
      item.how,
      item.doneCriteria,
      item.extra,
    ].any((s) => s != null && s.isNotEmpty);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: widget.highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.primary, width: 1.5),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasDetails ? () => setState(() => _expanded = !_expanded) : null,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: AlignmentDirectional.topStart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: done ? TextDecoration.lineThrough : null,
                          color: done ? theme.colorScheme.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                    if (hasDetails)
                      Icon(
                        _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    StatusChip(status: widget.status, onTap: widget.onCycleStatus),
                  ],
                ),
                if (_expanded) ...[
                  _Detail(label: RoadmapStrings.how, text: item.how),
                  _Detail(label: RoadmapStrings.doneCriteria, text: item.doneCriteria),
                  _Detail(label: RoadmapStrings.extra, text: item.extra),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 2),
          Text(text!, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
        ],
      ),
    );
  }
}
