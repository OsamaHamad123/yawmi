import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/insights_engine.dart';
import 'insights_cubit.dart';

/// I5 on Stats: "الخلاصة", 1–3 sentences from [InsightsEngine], or a calm
/// "log a few more days" line while the data can't support any.
class InsightsCard extends StatelessWidget {
  const InsightsCard({super.key, this.cubit});

  /// Injectable for widget tests.
  final InsightsCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider<InsightsCubit>(
    create: (_) => (cubit ?? sl<InsightsCubit>())..load(),
    child: BlocBuilder<InsightsCubit, InsightsState>(
      builder: (context, state) {
        if (state.loading && state.insights.isEmpty) return const SizedBox.shrink();
        return InsightsView(insights: state.insights);
      },
    ),
  );
}

class InsightsView extends StatelessWidget {
  const InsightsView({super.key, required this.insights});

  final List<Insight> insights;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      title: InsightsStrings.title,
      child: insights.isEmpty
          ? Text(InsightsStrings.notEnough, style: ds.type.body.copyWith(color: ds.colors.inkMuted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, insight) in insights.indexed) ...[
                  if (i > 0) SizedBox(height: ds.space.x3),
                  _Line(insight: insight),
                ],
              ],
            ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    // Down is muted, never red: the numbers inform, they don't scold.
    final (icon, color) = switch (insight.tone) {
      InsightTone.up => (DsIcons.trendUp, ds.colors.success),
      InsightTone.down => (DsIcons.trendDown, ds.colors.inkMuted),
      InsightTone.neutral => (DsIcons.info, ds.colors.inkMuted),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(top: ds.space.x1 / 2),
          child: ExcludeSemantics(child: DsIcon(icon, color: color, size: 20)),
        ),
        SizedBox(width: ds.space.x3),
        Expanded(child: Text(insight.text, style: ds.type.body)),
      ],
    );
  }
}
