import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/allocation.dart';
import 'allocation_sheet.dart';

/// "نسب التقسيم": percent per envelope (steps of 1, the vault gets the
/// rest). Returns the new settings or null when dismissed.
Future<AllocationSettings?> showAllocationSettingsSheet(
  BuildContext context, {
  required AllocationSettings current,
}) => showDsSheet<AllocationSettings>(
  context: context,
  title: MoneyStrings.allocationSettingsTitle,
  builder: (_) => AllocationSettingsForm(current: current),
);

class AllocationSettingsForm extends StatefulWidget {
  const AllocationSettingsForm({super.key, required this.current});

  final AllocationSettings current;

  @override
  State<AllocationSettingsForm> createState() => _AllocationSettingsFormState();
}

class _AllocationSettingsFormState extends State<AllocationSettingsForm> {
  late final Map<Envelope, int> _p = {
    for (final e in AllocationSettings.splittable)
      e: widget.current.percentOf(e),
  };

  AllocationSettings get _settings => AllocationSettings(Map.of(_p));

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = _settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          MoneyStrings.allocationSettingsHint,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x2),
        for (final e in AllocationSettings.splittable)
          Padding(
            padding: EdgeInsets.only(bottom: ds.space.x2),
            child: Row(
              children: [
                DsIcon(
                  AllocationForm.icon(e),
                  size: 22,
                  color: ds.colors.primary,
                ),
                SizedBox(width: ds.space.x2),
                Expanded(
                  child: Text(AllocationForm.label(e), style: ds.type.bodyL),
                ),
                // DsStepper expands; give it a fixed width inside the row.
                SizedBox(
                  width: 176,
                  child: DsStepper(
                    key: ValueKey('pct-${e.name}'),
                    compact: true,
                    label: AllocationForm.label(e),
                    value: _p[e]!,
                    max: 100,
                    format: MoneyStrings.percent,
                    onChanged: (v) => setState(() => _p[e] = v),
                  ),
                ),
              ],
            ),
          ),
        Text(
          s.isValid
              ? MoneyStrings.percentRest(s.percentOf(Envelope.vault))
              : MoneyStrings.percentTooMuch,
          style: ds.type.body.copyWith(
            color: s.isValid ? ds.colors.inkMuted : ds.colors.warning,
          ),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          label: MoneyStrings.save,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: s.isValid ? () => Navigator.of(context).pop(s) : null,
        ),
      ],
    );
  }
}
