import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/money_calculator.dart';
import 'money_format.dart';

/// Last-30-days spending: EGP and USD side by side, plus a combined total
/// when an exchange rate is known.
class TotalsCard extends StatelessWidget {
  const TotalsCard({super.key, required this.overview});

  final MoneyOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final combined = overview.last30.inEgp(overview.rate);
    return SectionCard(
      title: MoneyStrings.last30Days,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Total(
                  label: MoneyStrings.spentEgp,
                  value: MoneyFormat.amount(overview.last30.egp, Currency.egp),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Total(
                  label: MoneyStrings.spentUsd,
                  value: MoneyFormat.amount(overview.last30.usd, Currency.usd),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            combined != null
                ? MoneyStrings.approxTotalEgp(MoneyFormat.number(combined))
                : MoneyStrings.noRateHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
