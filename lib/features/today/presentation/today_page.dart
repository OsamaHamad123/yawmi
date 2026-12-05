import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../focus/presentation/focus_cubit.dart';
import '../../focus/presentation/focus_page.dart';
import '../../focus/presentation/focus_state.dart';
import 'sheets/counter_sheet.dart';
import 'today_actions.dart';
import 'today_cubit.dart';
import 'today_state.dart';
import 'widgets/expense_summary.dart';
import 'widgets/habit_grid.dart';
import 'widgets/today_now_card.dart';
import 'widgets/today_prayer_strip.dart';
import 'widgets/today_top_bar.dart';

/// اليوم: everything you log daily, above the fold on a 6" phone
/// (UX 03 §4.2): top bar, NowCard, prayer strip, habit tiles, expenses row.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  // The session cubit (shared with the quick-log sheets); not closed here.
  late final TodayCubit _cubit = sl<TodayCubit>();
  late final TodayActions _actions = TodayActions(_cubit);
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Emits from cache synchronously, so the first frame is ready.
    unawaited(_cubit.load());
    // Pills turn "missed", the NowCard moves on, "أذّن من ١٢ د" counts up.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => _cubit.tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: Scaffold(
      backgroundColor: context.ds.colors.bg,
      body: SafeArea(
        child: BlocBuilder<TodayCubit, TodayState>(
          builder: (context, s) {
            if (!s.loaded) return const SizedBox.shrink();
            return _TodayBody(state: s, cubit: _cubit, actions: _actions);
          },
        ),
      ),
    ),
  );
}

class _TodayBody extends StatelessWidget {
  const _TodayBody({required this.state, required this.cubit, required this.actions});

  final TodayState state;
  final TodayCubit cubit;
  final TodayActions actions;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = state;
    final gap = SizedBox(height: ds.space.x3);
    final a = actions;
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(ds.space.x4, ds.space.x1, ds.space.x4, ds.space.x6),
        children: [
          TodayTopBar(
            date: s.date,
            canGoNext: s.canGoNext,
            programStarted: s.programStarted,
            week: s.week,
            phase: s.phase,
            onPrevious: () => cubit.changeDate(-1),
            onNext: () => cubit.changeDate(1),
            onAccount: () => context.push(Routes.settings),
          ),
          SizedBox(height: ds.space.x2),
          if (!s.live) ...[
            PastDayBanner(date: s.date, onBack: cubit.goToToday),
            gap,
          ],
          if (s.suggestion case final suggestion?) ...[
            TodayNowCard(
              suggestion: suggestion,
              now: cubit.now(),
              onLogPrayer: () => a.logPrayer(context),
              onWake: () => a.wakeNow(context),
              onWakeOther: () => a.openTime(context, sleep: false),
              onGym: () => a.logGym(context),
              onSleep: () => a.sleepNow(context),
            ),
            gap,
          ],
          if (s.prayerTimes case final times?)
            TodayPrayerStrip(
              times: times,
              statuses: s.statuses,
              onTap: cubit.togglePrayer,
              onLongPress: (p) => a.openPrayer(context, p),
            ),
          gap,
          _FocusAware(
            builder: (focusLive) => HabitGrid(
              state: s,
              focusLive: focusLive,
              actions: HabitActions(
                onQuranTap: cubit.incrementQuran,
                onQuranMinus: cubit.decrementQuran,
                onQuranSheet: () => a.openCounter(context, CounterKind.quran),
                onGymTap: cubit.toggleGym,
                onWakeTap: () => a.wakeNow(context),
                onWakeSheet: () => a.openTime(context, sleep: false),
                onSleepTap: () => a.sleepNow(context),
                onSleepSheet: () => a.openTime(context, sleep: true),
                // E1: the tile opens the timer; long-press still edits the count.
                onFocusTap: () => openFocusPage(context),
                onFocusMinus: cubit.decrementFocus,
                onFocusSheet: () => a.openCounter(context, CounterKind.focus),
                onEnglishTap: () => a.openEnglish(context),
              ),
            ),
          ),
          gap,
          ExpenseSummary(
            expenses: s.expenses,
            totals: s.totals,
            onAdd: () => a.openExpense(context),
            onDelete: (e) => a.deleteExpense(context, e),
          ),
        ],
      ),
    );
  }
}

/// Feeds the focus tile the live session ("باقي ١٢ د") from the app-wide
/// [FocusCubit], rebuilding only when the shown minute changes. Without a
/// registered focus feature (some tests) the tile just shows the count.
class _FocusAware extends StatelessWidget {
  const _FocusAware({required this.builder});

  final Widget Function(String? focusLive) builder;

  static String? _label(FocusState f) => switch (f.phase) {
    FocusPhase.running => FocusStrings.tileRunning((f.remaining.inSeconds / 60).ceil()),
    FocusPhase.paused => FocusStrings.tilePaused,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    if (!sl.isRegistered<FocusCubit>()) return builder(null);
    return BlocBuilder<FocusCubit, FocusState>(
      bloc: sl<FocusCubit>(),
      buildWhen: (a, b) => _label(a) != _label(b),
      builder: (_, f) => builder(_label(f)),
    );
  }
}
