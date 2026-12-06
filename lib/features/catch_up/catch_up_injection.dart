import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/quick_log.dart';
import '../../core/router/routes.dart';
import '../today/presentation/today_actions.dart';
import '../today/presentation/today_cubit.dart';
import 'presentation/catch_up_cubit.dart';

/// Wires the nightly catch-up. Call after the today feature: it replaces
/// Today's `shutdown` quick-log handler, so the 21:30 nudge
/// (`daab://log/shutdown`) opens the catch-up when something is still
/// unlogged and the evening ritual otherwise. The catch-up's done screen
/// hands off to the ritual, so the nudge always ends there.
void registerCatchUpFeature(GetIt sl) {
  TodayCubit today() => sl<TodayCubit>()..ensureLoaded();

  TodayActions.catchUp = (
    pending: (cubit) => pendingCatchUp(cubit).isNotEmpty,
    open: (context) => context.push<void>(Routes.catchUp),
  );

  if (!sl.isRegistered<QuickLogRegistry>()) return;
  Future<void> openEvening(BuildContext context, QuickLogRequest _) async {
    final cubit = today();
    if (pendingCatchUp(cubit).isEmpty) return TodayActions(cubit).openShutdown(context);
    await context.push<void>(Routes.catchUp);
  }

  sl<QuickLogRegistry>()
    ..register(QuickLogKind.catchUp, openEvening)
    ..register(QuickLogKind.shutdown, openEvening);
}
