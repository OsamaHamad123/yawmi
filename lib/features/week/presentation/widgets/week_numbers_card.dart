import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';
import '../../../money/domain/money_repository.dart';
import '../../../stats/domain/stats_repository.dart';
import '../../domain/week_numbers.dart';

/// Plan v3's Friday read, live all week: $ received · outreach · days up
/// by 9. Reads the caches only; re-reads when money or days change.
class WeekNumbersCard extends StatefulWidget {
  const WeekNumbersCard({
    super.key,
    required this.money,
    required this.days,
    required this.weekStart,
    this.today = DateTime.now,
  });

  final MoneyRepository money;
  final StatsRepository days;
  final DateTime weekStart;
  final DateTime Function() today;

  @override
  State<WeekNumbersCard> createState() => _WeekNumbersCardState();
}

class _WeekNumbersCardState extends State<WeekNumbersCard> {
  final _subs = <StreamSubscription<void>>[];

  @override
  void initState() {
    super.initState();
    for (final s in [widget.money.changes, widget.days.changes]) {
      _subs.add(
        s.listen((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final end = Dates.addDays(widget.weekStart, 6);
    final n = WeekNumbers.of(
      income: widget.money.cachedIncome(widget.weekStart, end),
      usdEgpRate: widget.money.usdEgpRate,
      days: widget.days.cachedDays(widget.weekStart, end),
    );
    // Days so far this week (1..7): "woke by 9" reads as X of those.
    final soFar = (Dates.dateOnly(widget.today()).difference(widget.weekStart).inDays + 1).clamp(
      1,
      7,
    );
    Widget cell(String key, String value, String caption) => Expanded(
      child: Semantics(
        container: true,
        label: '$caption $value',
        excludeSemantics: true,
        child: Column(
          key: ValueKey(key),
          children: [
            Text(value, style: ds.type.numeric(ds.type.title)),
            SizedBox(height: ds.space.x1),
            Text(caption, style: ds.type.caption.copyWith(color: ds.colors.inkMuted)),
          ],
        ),
      ),
    );
    return DsCard(
      key: const ValueKey('week-numbers'),
      title: WeekStrings.numbersTitle,
      child: Row(
        children: [
          cell('week-numbers-received', arNum('\$${n.receivedUsd}'), WeekStrings.numbersReceived),
          cell('week-numbers-outreach', arNum(n.outreach), WeekStrings.numbersOutreach),
          cell(
            'week-numbers-woke',
            WeekStrings.numbersOutOf(n.wokeByNine, soFar),
            WeekStrings.numbersWoke,
          ),
        ],
      ),
    );
  }
}
