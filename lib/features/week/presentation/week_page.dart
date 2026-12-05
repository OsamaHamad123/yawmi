import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';
import 'week_cubit.dart';
import 'week_state.dart';
import 'widgets/area_items_group.dart';
import 'widgets/free_tasks_section.dart';
import 'widgets/review_card.dart';
import 'widgets/week_header.dart';

class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<WeekCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text(WeekStrings.title)),
      body: BlocBuilder<WeekCubit, WeekState>(
        builder: (context, state) {
          final position = state.position;
          if (state.loading || position == null) return const LoadingView();
          final cubit = context.read<WeekCubit>();
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                WeekHeader(position: position, done: state.doneCount, total: state.totalCount),
                if (state.review != null) ReviewCard(review: state.review!),
                if (state.groups.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: EmptyView(message: WeekStrings.noItems),
                  ),
                for (final g in state.groups)
                  AreaItemsGroup(
                    key: ValueKey(g.area.id),
                    group: g,
                    statusOf: state.statusOf,
                    onCycleStatus: cubit.cycleStatus,
                  ),
                FreeTasksSection(state: state),
              ],
            ),
          );
        },
      ),
    ),
  );
}
