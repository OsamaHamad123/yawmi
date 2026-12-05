import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/month_money.dart';
import 'money_format.dart';

/// "صرفت هالشهر" + the one number that matters, the USD equivalent, this
/// month's income and spend-of-income bar. Missing rate → an inline action
/// instead of instructions (UX §1.5).
class MonthHero extends StatelessWidget {
  const MonthHero({super.key, required this.month, required this.onSetRate});

  final MonthMoney month;
  final VoidCallback onSetRate;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final rate = month.rate;
    final spendEgp = month.spendEgp;
    final headline = spendEgp != null ? MoneyFormat.egp(spendEgp) : MoneyFormat.both(month.spend);
    final ratio = month.spendOfIncome;
    final incomeText = month.income.isZero
        ? MoneyStrings.noIncomeYet
        : MoneyStrings.incomeThisMonth(MoneyFormat.both(month.income));
    return DsCard(
      semanticLabel: '${MoneyStrings.spentThisMonth} $headline',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(MoneyStrings.spentThisMonth, style: ds.type.label.copyWith(color: c.inkMuted)),
          SizedBox(height: ds.space.x1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(headline, style: ds.type.numeralXl),
          ),
          if (rate != null && spendEgp != null && spendEgp > 0)
            Text(
              MoneyStrings.approxEgp(MoneyFormat.amount(spendEgp / rate, Currency.usd)),
              style: ds.type.body.copyWith(color: c.inkMuted),
            ),
          if (!month.workSpend.isZero)
            Text(
              MoneyStrings.workThisMonth(MoneyFormat.both(month.workSpend)),
              style: ds.type.caption.copyWith(color: c.inkMuted),
            ),
          SizedBox(height: ds.space.x2),
          Text(incomeText, style: ds.type.body),
          if (ratio != null) ...[
            SizedBox(height: ds.space.x2),
            DsProgressBar(
              value: ratio,
              color: ratio >= 1 ? c.warning : c.primary,
              semanticLabel: MoneyStrings.spendOfIncome((ratio * 100).round()),
            ),
            SizedBox(height: ds.space.x1),
            Text(
              MoneyStrings.spendOfIncome((ratio * 100).round()),
              style: ds.type.caption.copyWith(color: c.inkMuted),
            ),
          ],
          if (rate == null) ...[
            SizedBox(height: ds.space.x3),
            Row(
              children: [
                DsIcon(DsIcons.info, size: 20, color: c.inkMuted),
                SizedBox(width: ds.space.x2),
                Expanded(child: Text(MoneyStrings.noRate, style: ds.type.body)),
                DsButton(
                  label: MoneyStrings.setRate,
                  variant: DsButtonVariant.ghost,
                  size: DsButtonSize.small,
                  onPressed: onSetRate,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
