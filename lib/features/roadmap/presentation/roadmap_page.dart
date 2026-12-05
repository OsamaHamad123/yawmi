import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import 'roadmap_cubit.dart';
import 'roadmap_state.dart';
import 'widgets/areas_overview.dart';

class RoadmapPage extends StatelessWidget {
  const RoadmapPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RoadmapCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text(RoadmapStrings.title)),
      body: BlocBuilder<RoadmapCubit, RoadmapState>(
        builder: (context, state) {
          if (state.loading) return const DsLoading();
          final ds = context.ds;
          final cubit = context.read<RoadmapCubit>();
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.screen,
                ds.space.x2,
                ds.space.screen,
                ds.space.x6,
              ),
              children: [
                if (state.areas.isEmpty)
                  const DsEmptyState(message: RoadmapStrings.emptyPlan)
                else ...[
                  Padding(
                    padding: EdgeInsetsDirectional.only(bottom: ds.space.x2),
                    child: Text(
                      '${S.week(state.week)} · ${S.phase(state.phase)}',
                      style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                    ),
                  ),
                  AreasOverview(
                    state: state,
                    onOpenArea: (id) => context.go(Routes.roadmapArea(id)),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
