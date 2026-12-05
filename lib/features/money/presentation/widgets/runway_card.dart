import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/month_money.dart';
import 'money_format.dart';

/// "كم بيكفّي؟": one sentence first, then the numbers behind it.
class RunwayCard extends StatelessWidget {
  const RunwayCard({super.key, required this.runway});

  /// Null when there is nothing to measure against (no limits, no income).
  final Runway? runway;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final r = runway;
    if (r == null) {
      return DsCard(
        title: MoneyStrings.runwayTitle,
        child: Text(
          MoneyStrings.runwayNeedsBase,
          style: ds.type.body.copyWith(color: c.inkMuted),
        ),
      );
    }

    final String headline;
    final IconData icon;
    final Color tint;
    if (r.exhausted) {
      (headline, icon, tint) = (MoneyStrings.runwayExhausted, DsIcons.warningCircle, c.warning);
    } else if (r.daysLeft == null) {
      (headline, icon, tint) = (MoneyStrings.runwayNoSpend, DsIcons.hourglass, c.primary);
    } else if (r.lastsTheMonth) {
      (headline, icon, tint) = (MoneyStrings.runwayLasts, DsIcons.checkCircle, c.success);
    } else {
      (headline, icon, tint) = (MoneyStrings.runwayDays(r.daysLeft!), DsIcons.hourglass, c.warning);
    }

    final details = [
      if (!r.exhausted) MoneyStrings.runwayRemaining(MoneyFormat.egp(r.remaining)),
      if (r.dailyPace > 0) MoneyStrings.runwayPace(MoneyFormat.egp(r.dailyPace)),
      MoneyStrings.runwayToMonthEnd(r.daysToMonthEnd),
      if (!r.exhausted && !r.lastsTheMonth)
        MoneyStrings.runwaySafe(MoneyFormat.egp(r.safePerDay)),
    ];

    return DsCard(
      title: MoneyStrings.runwayTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsIcon(icon, size: 24, color: tint),
              SizedBox(width: ds.space.x2),
              Expanded(child: Text(headline, style: ds.type.bodyL)),
            ],
          ),
          SizedBox(height: ds.space.x2),
          for (final line in details)
            Text(line, style: ds.type.body.copyWith(color: c.inkMuted)),
          SizedBox(height: ds.space.x1),
          Text(
            r.base == RunwayBase.limits
                ? MoneyStrings.runwayFromLimits
                : MoneyStrings.runwayFromIncome,
            style: ds.type.caption.copyWith(color: c.inkMuted),
          ),
        ],
      ),
    );
  }
}
