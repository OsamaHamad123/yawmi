import 'package:flutter/material.dart';

import '../../l10n/strings_ar.dart';
import '../../sync/sync_queue.dart';

/// What a screen should tell the user about unsent writes.
enum SyncHealth { synced, pending, offline, problem }

/// Read-only view of [SyncQueue] for screens: the current status first,
/// then every change. Registered in DI; use it instead of the queue itself
/// so UI code can't enqueue or flush by accident.
class SyncStatusWatcher {
  SyncStatusWatcher(this._queue);

  final SyncQueue _queue;

  SyncStatus get current => _queue.status;

  /// Emits [current] immediately, then each [SyncQueue.statusChanges].
  Stream<SyncStatus> watch() async* {
    yield _queue.status;
    yield* _queue.statusChanges;
  }

  Stream<SyncHealth> watchHealth() => watch().map(healthOf).distinct();

  static SyncHealth healthOf(SyncStatus s) {
    if (s.deadLetters > 0) return SyncHealth.problem;
    if (s.pending > 0 && s.retryAt != null) return SyncHealth.offline;
    if (s.pending > 0) return SyncHealth.pending;
    return SyncHealth.synced;
  }
}

/// A tiny TopBar badge (03-ux `SyncBadge`): invisible when everything is
/// synced, otherwise one small icon with a tooltip. Drop it into an AppBar's
/// actions: `SyncIndicator(watcher: sl())`.
class SyncIndicator extends StatefulWidget {
  const SyncIndicator({super.key, required this.watcher});

  final SyncStatusWatcher watcher;

  @override
  State<SyncIndicator> createState() => _SyncIndicatorState();
}

class _SyncIndicatorState extends State<SyncIndicator> {
  // Created once: a new stream per build would resubscribe on every rebuild.
  late final Stream<SyncHealth> _health = widget.watcher.watchHealth();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SyncHealth>(
      stream: _health,
      initialData: SyncStatusWatcher.healthOf(widget.watcher.current),
      builder: (context, snap) {
        final scheme = Theme.of(context).colorScheme;
        final (IconData? icon, String text, Color color) = switch (snap.data ?? SyncHealth.synced) {
          SyncHealth.synced => (null, S.synced, scheme.primary),
          SyncHealth.pending => (
            Icons.cloud_upload_outlined,
            S.syncPending,
            scheme.onSurfaceVariant,
          ),
          SyncHealth.offline => (Icons.cloud_off_outlined, S.syncOffline, scheme.onSurfaceVariant),
          SyncHealth.problem => (Icons.sync_problem_outlined, S.syncProblem, scheme.error),
        };
        if (icon == null) return const SizedBox.shrink();
        return Tooltip(
          message: text,
          child: SizedBox.square(
            dimension: 48,
            child: Semantics(
              label: text,
              child: Icon(icon, size: 20, color: color),
            ),
          ),
        );
      },
    );
  }
}
