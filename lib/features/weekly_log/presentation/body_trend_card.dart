import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/body_trend.dart';
import 'weekly_log_cubit.dart';

/// G3 on Stats: latest weight / waist / energy with the change since the
/// previous month and the last few readings. Nothing at all until the
/// first monthly body check-in (no empty card nagging for data).
class BodyTrendCard extends StatelessWidget {
  const BodyTrendCard({super.key, this.cubit});

  /// Injectable for widget tests.
  final WeeklyLogCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider<WeeklyLogCubit>(
    create: (_) => (cubit ?? sl<WeeklyLogCubit>())..load(),
    child: BlocBuilder<WeeklyLogCubit, WeeklyLogState>(
      buildWhen: (a, b) => a.body != b.body,
      builder: (context, state) => state.body.isEmpty
          ? const SizedBox.shrink()
          : BodyTrendView(trend: state.body),
    ),
  );
}

class BodyTrendView extends StatelessWidget {
  const BodyTrendView({super.key, required this.trend});

  final BodyTrend trend;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final rows = [
      if (trend.weight case final w?)
        (DsIcons.heartbeat, WeeklyLogStrings.weightRow, w, WeeklyLogStrings.kg),
      if (trend.waist case final w?)
        (DsIcons.target, WeeklyLogStrings.waistRow, w, WeeklyLogStrings.cm),
      if (trend.energy case final e?)
        (DsIcons.lightning, WeeklyLogStrings.energyRow, e, WeeklyLogStrings.outOf10),
    ];
    return Padding(
      padding: EdgeInsetsDirectional.only(top: ds.space.x3),
      child: DsCard(
        title: WeeklyLogStrings.bodyCardTitle,
        areaId: 'health',
        padding: EdgeInsetsDirectional.only(top: ds.space.x4, bottom: ds.space.x2),
        child: Column(
          children: [
            for (final (icon, label, m, unit) in rows)
              DsListRow(
                title: label,
                leadingIcon: icon,
                trailingText: unit(m.latest),
                subtitle: _subtitle(m),
              ),
          ],
        ),
      ),
    );
  }

  /// Change first (one number), then the short series. A gain is not
  /// shown in red: the plan cares about the trend, not one month.
  static String _subtitle(BodyMetricTrend m) {
    final d = m.delta;
    final change = d == null
        ? WeeklyLogStrings.firstReading
        : d == 0
        ? WeeklyLogStrings.same
        : d > 0
        ? WeeklyLogStrings.up(arNum(d))
        : WeeklyLogStrings.down(arNum(-d));
    if (m.series.length < 3) return change;
    return '$change\n${WeeklyLogStrings.series(m.series.map(arNum).join(' ← '))}';
  }
}
