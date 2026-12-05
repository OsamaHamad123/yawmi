import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../../core/router/shell/sync_indicator.dart';
import '../../stats/presentation/stats_page.dart';

/// "التقدّم" tab: "how am I doing?" = stats + the plan.
///
/// Interim shell page (wave 3 redesigns it per 03-ux §4.7): a link card to
/// the Roadmap on top, then the existing [StatsPage] embedded as-is (its
/// own AppBar reads as the section title).
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.stats = const StatsPage()});

  /// Injectable so widget tests don't need the stats feature's DI.
  final Widget stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.navProgress),
        actions: [
          if (sl.isRegistered<SyncStatusWatcher>()) SyncIndicator(watcher: sl()),
          IconButton(
            tooltip: S.settings,
            onPressed: () => context.push(Routes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: ListTile(
              minTileHeight: 64,
              leading: Icon(Icons.map_outlined, color: theme.colorScheme.primary),
              title: const Text(S.progressRoadmapTitle),
              subtitle: const Text(S.progressRoadmapSubtitle),
              // chevron_right mirrors to ‹ in RTL ("go deeper").
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(Routes.roadmap),
            ),
          ),
          Expanded(
            // The outer AppBar already handled the status-bar inset.
            child: MediaQuery.removePadding(context: context, removeTop: true, child: stats),
          ),
        ],
      ),
    );
  }
}
