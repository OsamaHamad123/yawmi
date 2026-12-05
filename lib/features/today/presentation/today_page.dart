import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/state_views.dart';
import 'today_cubit.dart';
import 'today_state.dart';
import 'widgets/date_header.dart';
import 'widgets/habits_card.dart';
import 'widgets/prayer_row.dart';
import 'widgets/quick_expense_card.dart';
import 'widgets/today_header.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        // load() emits from cache synchronously, so the first frame is ready.
        create: (_) => sl<TodayCubit>()..load(),
        child: const _TodayView(),
      );
}

class _TodayView extends StatefulWidget {
  const _TodayView();

  @override
  State<_TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<_TodayView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Moves the next-prayer highlight and the header sun along with time.
    _ticker = Timer.periodic(
      const Duration(minutes: 1),
      (_) => context.read<TodayCubit>().tick(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _sleepNow(TodayCubit cubit) async {
    final messenger = ScaffoldMessenger.of(context);
    final shown = cubit.state.date;
    final target = await cubit.sleepNow();
    if (Dates.key(target) != Dates.key(shown)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(TodayStrings.sleepSavedOnYesterday)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TodayCubit>();
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<TodayCubit, TodayState>(
          builder: (context, s) {
            if (!s.loaded) return const LoadingView();
            return RefreshIndicator(
              onRefresh: cubit.refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  TodayHeader(now: DateTime.now()),
                  DateHeader(
                    date: s.date,
                    isToday: s.isToday,
                    canGoNext: s.canGoNext,
                    programStarted: s.programStarted,
                    week: s.week,
                    phase: s.phase,
                    onPrevious: () => cubit.changeDate(-1),
                    onNext: () => cubit.changeDate(1),
                  ),
                  const SizedBox(height: 8),
                  SectionCard(
                    title: TodayStrings.prayersTitle,
                    child: PrayerRow(
                      day: s.day,
                      times: s.prayerTimes,
                      next: s.nextPrayer,
                      onToggle: cubit.togglePrayer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  HabitsCard(
                    day: s.day,
                    showFocus: s.showFocus,
                    showEnglish: s.showEnglish,
                    onQuranPlus: cubit.incrementQuran,
                    onQuranMinus: cubit.decrementQuran,
                    onToggleGym: cubit.toggleGym,
                    onWakeNow: cubit.wakeNow,
                    onSleepNow: () => _sleepNow(cubit),
                    onSetWake: cubit.setWakeAt,
                    onSetSleep: cubit.setSleepAt,
                    onFocusPlus: cubit.incrementFocus,
                    onFocusMinus: cubit.decrementFocus,
                    onEnglishPlus: cubit.incrementEnglish,
                    onEnglishMinus: cubit.decrementEnglish,
                  ),
                  const SizedBox(height: 8),
                  QuickExpenseCard(
                    expenses: s.expenses,
                    totals: s.totals,
                    onAdd: cubit.addExpense,
                    onDelete: cubit.deleteExpense,
                    onRestore: cubit.restoreExpense,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
