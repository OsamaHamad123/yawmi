import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../domain/item_status.dart';

/// 3-state chip (لسا / شغّال / خلص). Tapping cycles to the next state.
/// Shared by the Week and Roadmap screens.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, required this.onTap});

  final ItemStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, icon, bg, fg) = switch (status) {
      ItemStatus.todo => (
        RoadmapStrings.statusTodo,
        Icons.radio_button_unchecked,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      ItemStatus.doing => (
        RoadmapStrings.statusDoing,
        Icons.timelapse_rounded,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      ItemStatus.done => (
        RoadmapStrings.statusDone,
        Icons.check_circle_rounded,
        scheme.primary,
        scheme.onPrimary,
      ),
    };
    return Semantics(
      button: true,
      hint: RoadmapStrings.tapToChange,
      // 48dp touch target around a compact visual chip.
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
