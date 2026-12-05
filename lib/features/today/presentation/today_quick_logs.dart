import 'package:flutter/widgets.dart';

import '../../../core/router/quick_log.dart';
import 'today_actions.dart';
import 'today_cubit.dart';

/// Plugs Today's logging into the shell's (+) sheet, app shortcuts and
/// `daab://log/...` links. Income and task belong to Money / Week.
///
/// [cubit] is a getter (not an instance) so the shared session cubit is
/// resolved when a log happens, after DI is complete. Returns a callback
/// that unregisters everything.
VoidCallback registerTodayQuickLogs(QuickLogRegistry registry, TodayCubit Function() cubit) {
  TodayActions actions() {
    final c = cubit()..ensureLoaded();
    return TodayActions(c);
  }

  final undo = [
    registry.register(
      QuickLogKind.expense,
      // From outside Today: always the live day, never a past day on screen.
      (context, _) {
        final a = actions();
        return a.openExpense(context, on: a.cubit.liveDate);
      },
    ),
    registry.register(QuickLogKind.prayer, (context, r) => actions().logPrayer(context, r.prayer)),
    registry.register(QuickLogKind.quran, (context, _) => actions().addQuran(context)),
    registry.register(QuickLogKind.gym, (context, _) => actions().logGym(context)),
    registry.register(QuickLogKind.focus, (context, _) => actions().addFocus(context)),
    registry.register(QuickLogKind.english, (context, _) {
      final a = actions();
      return a.openEnglish(context, on: a.cubit.liveDate);
    }),
    registry.register(QuickLogKind.sleep, (context, _) => actions().sleepNow(context)),
    // The 21:30 notification and `daab://log/shutdown` open the ritual.
    registry.register(QuickLogKind.shutdown, (context, _) => actions().openShutdown(context)),
  ];
  return () {
    for (final u in undo) {
      u();
    }
  };
}
