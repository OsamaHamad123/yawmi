import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/money_calculator.dart';
import 'money_format.dart';

/// "الراتب": this calendar month's income vs spending. With a rate both
/// sides are converted to EGP and we show what's left; without one each side
/// is shown in its own currencies.
class SalaryCard extends StatelessWidget {
  const SalaryCard({super.key, required this.overview});

  final MoneyOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rate = overview.rate;
    final income = overview.incomeThisMonth.inEgp(rate);
    final spend = overview.spendThisMonth.inEgp(rate);

    final incomeText = income != null
        ? MoneyFormat.amount(income, Currency.egp)
        : MoneyFormat.both(overview.incomeThisMonth);
    final spendText = spend != null
        ? MoneyFormat.amount(spend, Currency.egp)
        : MoneyFormat.both(overview.spendThisMonth);

    // Spend as a share of income (only meaningful in one currency).
    final ratio = (income != null && spend != null && income > 0)
        ? (spend / income).clamp(0.0, 1.0)
        : null;

    return SectionCard(
      title: MoneyStrings.salary,
      trailing: Text(MoneyStrings.thisMonth, style: theme.textTheme.labelMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Line(label: MoneyStrings.incomeThisMonth, value: incomeText,
              color: theme.colorScheme.primary),
          const SizedBox(height: 6),
          _Line(label: MoneyStrings.spendThisMonth, value: spendText,
              color: theme.colorScheme.secondary),
          if (ratio != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio.toDouble(),
                minHeight: 10,
                color: theme.colorScheme.secondary,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 8),
            _Line(
              label: MoneyStrings.remaining,
              value: MoneyFormat.amount(income! - spend!, Currency.egp),
              color: theme.colorScheme.onSurface,
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
