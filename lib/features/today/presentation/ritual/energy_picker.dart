import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

/// Energy 1..5 (02-features B10) as five chips: number + word, selected
/// state by fill + check (not color alone). Tapping the selected chip
/// again clears it; that is up to [onChanged]'s owner.
class EnergyPicker extends StatelessWidget {
  const EnergyPicker({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Wrap(
      spacing: ds.space.x2,
      runSpacing: ds.space.x2,
      children: [
        for (var v = 1; v <= 5; v++)
          DsChip(
            key: ValueKey('energy-$v'),
            label: '${arNum(v)} · ${RitualStrings.energyLabel(v)}',
            selected: value == v,
            icon: v == 5 ? DsIcons.lightning : null,
            semanticLabel: RitualStrings.energySemantics(v),
            onSelected: (_) => onChanged(v),
          ),
      ],
    );
  }
}
