import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../../core/utils/dates.dart';
import '../../comeback/presentation/comeback_card.dart';
import '../../focus/presentation/focus_cubit.dart';
import '../../focus/presentation/focus_page.dart';
import '../../focus/presentation/focus_state.dart';
import '../../habits/presentation/widgets/custom_habit_tiles.dart';
import '../../milestones/presentation/widgets/milestone_card.dart';
import '../../notifications/presentation/anti_nag_card.dart';
import '../../notifications/presentation/anti_nag_cubit.dart';
import '../../prayer/presentation/widgets/travel_prompt.dart';
import '../../ramadan/presentation/ramadan_card.dart';
import 'sheets/counter_sheet.dart';
import 'today_actions.dart';
import 'today_cubit.dart';
import 'today_state.dart';
import 'widgets/day_reflection_card.dart';
import 'widgets/expense_summary.dart';
import 'widgets/habit_grid.dart';
import 'widgets/main_task_card.dart';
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
  // Optional (the notifications feature may not be wired, e.g. in tests).
  final AntiNagCubit? _nag = sl.isRegistered<AntiNagCubit>() ? sl<AntiNagCubit>() : null;
  Timer? _ticker;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Emits from cache synchronously, so the first frame is ready.
    unawaited(_cubit.load());
    // Pills turn "missed", the NowCard moves on, "أذّن من ١٢ د" counts up.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => _cubit.tick());
    // Every app open is an answer to the reminder in its window (L5).
    if (_nag case final nag?) {
      unawaited(nag.check());
      _lifecycle = AppLifecycleListener(onResume: () => unawaited(nag.check()));
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle?.dispose();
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
            return _TodayBody(state: s, cubit: _cubit, actions: _actions, nag: _nag);
          },
        ),
      ),
    ),
  );
}

class _TodayBody extends StatelessWidget {
  const _TodayBody({
    required this.state,
    required this.cubit,
    required this.actions,
    required this.nag,
  });

  final TodayState state;
  final TodayCubit cubit;
  final TodayActions actions;
  final AntiNagCubit? nag;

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
            hijri: switch (s.hijri) {
              final h? => RamadanStrings.hijriDate(h.day, h.month, h.year),
              null => null,
            },
          ),
          SizedBox(height: ds.space.x2),
          TravelPrompt(onCityChanged: cubit.refresh), // WS5: "مسافر؟", once per trip
          if (!s.live) ...[PastDayBanner(date: s.date, onBack: cubit.goToToday), gap],
          if (s.suggestion case final suggestion?) ...[
            TodayNowCard(
              suggestion: suggestion,
              now: cubit.now(),
              onLogPrayer: () => a.logPrayer(context),
              onWake: () => a.wakeNow(context),
              onWakeOther: () => a.openTime(context, sleep: false),
              onGym: () => a.logGym(context),
              onSleep: () => a.sleepNow(context),
              onShutdown: () => a.openShutdown(context),
              onShutdownLater: a.skipShutdown,
            ),
            gap,
          ],
          if (s.prayerTimes case final times?)
            TodayPrayerStrip(
              times: times,
              statuses: s.statuses,
              onTap: (p) => unawaited(a.tapPrayer(context, p)),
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
          // B12: the user's own yes/no habits (none = nothing shown).
          CustomHabitTiles(date: s.date),
          gap,
          // Messages (comeback, milestone, anti-nag) sit below the logging
          // rows: the NowCard and the tiles are what Today is opened for
          // (UX audit 2026-12-06). Live day only.
          if (s.live) ...[ComebackCard(date: s.date), const MilestoneCard()],
          if (nag case final nag? when s.live)
            AntiNagCard(cubit: nag, onMove: () => context.push(Routes.settings)),
          if (s.ramadan case final ramadan?) ...[
            RamadanCard(
              day: ramadan,
              quranPages: s.day.quranPages,
              tarawih: s.day.tarawih,
              gymDay: s.gymDay,
              onTarawih: cubit.toggleTarawih,
            ),
            gap,
          ],
          ExpenseSummary(
            expenses: s.expenses,
            totals: s.totals,
            onAdd: () => a.openExpense(context),
            onDelete: (e) => a.deleteExpense(context, e),
          ),
          gap,
          // Below the fold on purpose (UX §4.2): the logging rows above
          // must all fit on a 6" phone; the evening card and the 07:30
          // notification already bring the main task to the front.
          if (s.live || s.day.mainTask != null) ...[
            MainTaskCard(
              task: s.day.mainTask,
              done: s.day.mainTaskDone,
              live: s.live,
              onEdit: () => a.openMainTask(context),
              onToggle: () => a.toggleMainTask(context),
            ),
            gap,
          ],
          DayReflectionCard(
            dateKey: Dates.key(s.date),
            energy: s.day.energy,
            note: s.day.note,
            // Asked in the evening ritual; editable here on past days.
            showEnergy: !s.live || s.day.energy != null,
            onEnergy: (v) => cubit.setEnergy(v, on: s.date),
            onNote: (t) => cubit.setNote(t, on: s.date),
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
