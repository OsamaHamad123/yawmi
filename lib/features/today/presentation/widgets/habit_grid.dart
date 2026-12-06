import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';
import '../../domain/english_check.dart';
import '../today_state.dart';
import 'balanced_rows.dart';
import 'today_format.dart';

/// Callbacks of the habit tiles; the page wires them to cubit/sheets.
class HabitActions {
  const HabitActions({
    required this.onQuranTap,
    required this.onQuranMinus,
    required this.onQuranSheet,
    required this.onGymTap,
    required this.onWakeTap,
    required this.onWakeSheet,
    required this.onSleepTap,
    required this.onSleepSheet,
    required this.onFocusTap,
    required this.onFocusMinus,
    required this.onFocusSheet,
    required this.onEnglishTap,
  });

  final VoidCallback onQuranTap;
  final VoidCallback onQuranMinus;
  final VoidCallback onQuranSheet;
  final VoidCallback onGymTap;
  final VoidCallback onWakeTap;
  final VoidCallback onWakeSheet;
  final VoidCallback onSleepTap;
  final VoidCallback onSleepSheet;
  final VoidCallback onFocusTap;
  final VoidCallback onFocusMinus;
  final VoidCallback onFocusSheet;

  /// Opens the English checks sheet (K2).
  final VoidCallback onEnglishTap;
}

/// Today's habit tiles: tap = the quick action, long-press = its sheet.
/// Only what is relevant shows (focus/English when their area is active,
/// one sleep-or-wake tile by time of day), and the rows rebalance so there
/// is no empty slot. 3 columns, 2 above 130% text, 1 above 170% (UX §9.4).
class HabitGrid extends StatelessWidget {
  const HabitGrid({super.key, required this.state, required this.actions, this.focusLive});

  final TodayState state;
  final HabitActions actions;

  /// A focus session is running / paused: what the focus tile shows instead
  /// of the count ("باقي ١٢ د"). Null = no session.
  final String? focusLive;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final columns = scale > 1.7 ? 1 : (scale > 1.3 ? 2 : 3);
    final d = state.day;
    final a = actions;
    final tiles = <Widget>[
      _quran(d, a),
      _gym(d, a),
      if (state.sleepWake != SleepWakeSlot.sleep) _wake(d, a),
      if (state.sleepWake != SleepWakeSlot.wake) _sleep(d, a),
      if (state.showFocus) _focus(d, a),
      if (state.showEnglish) _english(d, a),
    ];
    return BalancedRows(columns: columns, gap: context.ds.space.x2, children: tiles);
  }

  Widget _quran(DayLog d, HabitActions a) {
    // Ramadan's own wird wins when set (10 / 20 pages).
    final target = switch (state.ramadan?.quranTarget) {
      final r? when r > 0 => r,
      _ => state.quranTarget,
    };
    return _quranTile(d, a, target);
  }

  Widget _quranTile(DayLog d, HabitActions a, int target) => DsHabitTile(
    key: const ValueKey('tile-quran'),
    icon: DsIcons.bookOpen,
    activeIcon: DsIconsFill.bookOpen,
    title: TodayStrings.quran,
    value: arNum(d.quranPages),
    caption: TodayStrings.pagesOfTarget(target),
    done: d.quranPages >= target,
    onTap: a.onQuranTap,
    onLongPress: a.onQuranSheet,
    semanticLabel: TodayStrings.quranSemantics(d.quranPages, target),
    semanticHint: TodayStrings.hintAddPage,
    semanticActions: {
      TodayStrings.actionDecrease: a.onQuranMinus,
      TodayStrings.actionEdit: a.onQuranSheet,
    },
  );

  Widget _gym(DayLog d, HabitActions a) => DsHabitTile(
    key: const ValueKey('tile-gym'),
    icon: DsIcons.barbell,
    activeIcon: DsIconsFill.barbell,
    title: TodayStrings.gym,
    value: d.gym
        ? TodayStrings.gymDone
        : (state.gymDay ? TodayStrings.gymToday : TodayStrings.gymRest),
    done: d.gym,
    highlight: state.gymDay && !d.gym && state.live,
    onTap: a.onGymTap,
    haptic: DsHaptic.log,
    semanticLabel: TodayStrings.gymSemantics(done: d.gym, gymDay: state.gymDay),
  );

  Widget _wake(DayLog d, HabitActions a) {
    final time = TodayFormat.clock(d.wakeAt);
    return DsHabitTile(
      key: const ValueKey('tile-wake'),
      icon: DsIcons.sun,
      activeIcon: DsIconsFill.sun,
      title: TodayStrings.wake,
      value: time ?? TodayStrings.noTime,
      caption: time == null && state.live ? TodayStrings.tapToLog : null,
      done: time != null,
      onTap: time == null && state.live ? a.onWakeTap : a.onWakeSheet,
      onLongPress: a.onWakeSheet,
      haptic: time == null ? DsHaptic.log : DsHaptic.selection,
      semanticLabel: TodayStrings.timeSemantics(TodayStrings.wake, time),
      semanticActions: {TodayStrings.actionEdit: a.onWakeSheet},
    );
  }

  Widget _sleep(DayLog d, HabitActions a) {
    final time = TodayFormat.clock(d.sleepAt);
    return DsHabitTile(
      key: const ValueKey('tile-sleep'),
      icon: DsIcons.moon,
      activeIcon: DsIconsFill.moon,
      title: TodayStrings.sleep,
      value: time ?? TodayStrings.noTime,
      caption: time == null && state.live ? TodayStrings.nowSleepCta : null,
      done: time != null,
      onTap: time == null && state.live ? a.onSleepTap : a.onSleepSheet,
      onLongPress: a.onSleepSheet,
      haptic: time == null ? DsHaptic.log : DsHaptic.selection,
      semanticLabel: TodayStrings.timeSemantics(TodayStrings.sleep, time),
      semanticActions: {TodayStrings.actionEdit: a.onSleepSheet},
    );
  }

  Widget _focus(DayLog d, HabitActions a) => DsHabitTile(
    key: const ValueKey('tile-focus'),
    icon: DsIcons.target,
    activeIcon: DsIconsFill.target,
    title: TodayStrings.focus,
    value: focusLive ?? arNum(d.focusSessions),
    caption: focusLive == null ? TodayStrings.sessionsUnit(d.focusSessions) : null,
    done: d.focusSessions > 0,
    // A running session gets the amber "now" dot.
    highlight: focusLive != null,
    onTap: a.onFocusTap,
    onLongPress: a.onFocusSheet,
    semanticLabel: TodayStrings.focusSemantics(d.focusSessions),
    semanticHint: FocusStrings.openTimer,
    semanticActions: {
      TodayStrings.actionDecrease: a.onFocusMinus,
      TodayStrings.actionEdit: a.onFocusSheet,
    },
  );

  Widget _english(DayLog d, HabitActions a) {
    final done = EnglishCheck.doneCount(d.englishChecks);
    final total = EnglishCheck.values.length;
    return DsHabitTile(
      key: const ValueKey('tile-english'),
      icon: DsIcons.translate,
      activeIcon: DsIconsFill.translate,
      title: TodayStrings.english,
      value: EnglishStrings.tileValue(done, total),
      caption: EnglishStrings.tileCaption,
      done: done > 0,
      onTap: a.onEnglishTap,
      onLongPress: a.onEnglishTap,
      semanticLabel: EnglishStrings.semantics(done, total),
      semanticHint: EnglishStrings.hintOpen,
    );
  }
}
