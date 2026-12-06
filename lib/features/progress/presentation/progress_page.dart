import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/shell/sync_indicator.dart';
import '../../stats/presentation/stats_cubit.dart';
import '../../stats/presentation/stats_page.dart';

/// "التقدّم" tab: "how am I doing?", in three segments (ملخّص · الجسم ·
/// السنة) with the 7 / 30 day toggle pinned on top.
///
/// One home per destination: the plan lives in Week and Settings open from
/// Today's account icon, so neither has an entry here.
class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, this.statsCubit});

  /// Injectable for widget tests; defaults to `sl<StatsCubit>()`.
  final StatsCubit Function()? statsCubit;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  // Kept while the tab is alive (the shell's IndexedStack keeps it).
  var _segment = ProgressSegment.summary;

  @override
  Widget build(BuildContext context) => BlocProvider<StatsCubit>(
    create: (_) => (widget.statsCubit ?? sl.get<StatsCubit>)()..load(),
    child: DsScreen(
      title: S.navProgress,
      actions: [if (sl.isRegistered<SyncStatusWatcher>()) SyncIndicator(watcher: sl())],
      pinned: ProgressControls(segment: _segment, onSegment: (s) => setState(() => _segment = s)),
      body: StatsView(segment: _segment),
    ),
  );
}
