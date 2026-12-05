import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/allocation.dart';
import '../../domain/money_calculator.dart';
import 'allocation_sheet.dart';
import 'money_format.dart';

/// J4: this month's income splits per envelope, compact (one line each),
/// plus the way into "النسب".
class EnvelopesCard extends StatelessWidget {
  const EnvelopesCard({
    super.key,
    required this.envelopes,
    required this.unsplit,
    required this.onEditPercents,
  });

  final Map<Envelope, CurrencyAmounts> envelopes;

  /// This month's income rows that were not split yet.
  final int unsplit;
  final VoidCallback onEditPercents;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final muted = ds.type.body.copyWith(color: ds.colors.inkMuted);
    return DsCard(
      title: MoneyStrings.envelopesTitle,
      actionLabel: MoneyStrings.allocationSettings,
      onAction: onEditPercents,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (envelopes.isEmpty)
            Text(MoneyStrings.envelopesEmpty, style: muted)
          else
            for (final e in Envelope.values)
              if (envelopes[e] != null)
                Padding(
                  padding: EdgeInsets.only(bottom: ds.space.x2),
                  child: Row(
                    children: [
                      DsIcon(
                        AllocationForm.icon(e),
                        size: 20,
                        color: ds.colors.primary,
                      ),
                      SizedBox(width: ds.space.x2),
                      Expanded(
                        child: Text(
                          AllocationForm.label(e),
                          style: ds.type.body,
                        ),
                      ),
                      Text(
                        MoneyFormat.both(envelopes[e]!),
                        style: ds.type.numeric(ds.type.label),
                      ),
                    ],
                  ),
                ),
          if (unsplit > 0) ...[
            SizedBox(height: ds.space.x1),
            Text(
              MoneyStrings.unsplitIncome(unsplit),
              style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}
