import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/area.dart';
import '../../domain/journey.dart';
import '../roadmap_state.dart';

/// Inactive areas folded into one line per start phase: «بتبدأ في المرحلة ٢»
/// with the names underneath. A tap unfolds them (each opens its detail).
class LaterPhases extends StatelessWidget {
  const LaterPhases({super.key, required this.state, required this.onOpenArea});

  final RoadmapState state;
  final ValueChanged<String> onOpenArea;

  @override
  Widget build(BuildContext context) {
    final groups = Journey.laterByPhase(state.areas, state.phase);
    if (groups.isEmpty) return const SizedBox.shrink();
    final ds = context.ds;
    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, e) in groups.entries.indexed) ...[
            if (i > 0) Divider(height: 1, color: ds.colors.line),
            _PhaseGroup(
              key: ValueKey('later-phase-${e.key}'),
              phase: e.key,
              areas: e.value,
              onOpenArea: onOpenArea,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhaseGroup extends StatefulWidget {
  const _PhaseGroup({
    super.key,
    required this.phase,
    required this.areas,
    required this.onOpenArea,
  });

  final int phase;
  final List<Area> areas;
  final ValueChanged<String> onOpenArea;

  @override
  State<_PhaseGroup> createState() => _PhaseGroupState();
}

class _PhaseGroupState extends State<_PhaseGroup> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: DsListRow(
            title: RoadmapStrings.startsInPhase(widget.phase),
            subtitle: widget.areas.map((a) => a.nameAr).join('، '),
            leadingIcon: DsIcons.hourglass,
            leadingColor: c.inkMuted,
            trailing: DsIcon(_open ? DsIcons.caretUp : DsIcons.caretDown, color: c.inkMuted),
            onTap: () => setState(() => _open = !_open),
          ),
        ),
        if (_open)
          for (final a in widget.areas)
            DsListRow(
              key: ValueKey('later-${a.id}'),
              title: a.nameAr,
              subtitle: RoadmapStrings.phaseStartsAt(
                a.phaseStart,
                AreaSummary.firstWeekOfPhase(a.phaseStart),
              ),
              leading: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: c.area(a.id).withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              trailing: DsIcon(DsIcons.caretRight, color: c.inkMuted, size: 18),
              onTap: () => widget.onOpenArea(a.id),
            ),
      ],
    );
  }
}
