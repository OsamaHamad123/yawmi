import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';
import '../../../../core/utils/dates.dart';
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
    this.onTarawihTap,
    this.onOutreachTap,
    this.onOutreachMinus,
    this.onOutreachSheet,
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

  /// Ramadan mode: tarawih yes/no (the tile that replaced the Ramadan card).
  final VoidCallback? onTarawihTap;

  /// Work outreach: +1, −1, and the counter sheet.
  final VoidCallback? onOutreachTap;
  final VoidCallback? onOutreachMinus;
  final VoidCallback? onOutreachSheet;
}

/// Today's habit tiles: tap = the quick action, long-press = its sheet.
/// Which tiles show, and in what order, is [TodayState.tiles] (phase, time
/// of day, the per-tile setting, the live-day budget); the rows rebalance
/// so there is no empty slot. Tiles with a goal have three states: empty,
/// partial (a bar), goal met (filled). 3 columns, 2 above 130% text, 1 above 170% (UX §9.4).
class HabitGrid extends StatelessWidget {
  const HabitGrid({super.key, required this.state, required this.actions, this.focusLive});

  final TodayState state;
  final HabitActions actions;

  /// A focus session is running / paused: what the focus tile shows instead
  /// of the count ("باقي ١٢ د"). Null = no session.
  final String? focusLive;

  /// From this hour an unlogged wake-up tile asks "at what time?".
  static const wakeNowUntilHour = 10;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final columns = scale > 1.7 ? 1 : (scale > 1.3 ? 2 : 3);
    final d = state.day;
    final a = actions;
    final tiles = <Widget>[
      for (final t in state.tiles)
        switch (t) {
          TodayTile.quran => _quran(d, a),
          TodayTile.tarawih => _tarawih(d, a),
          TodayTile.outreach => _outreach(d, a),
          TodayTile.gym => _gym(d, a),
          TodayTile.wake => _wake(d, a),
          TodayTile.sleep => _sleep(d, a),
          TodayTile.focus => _focus(d, a),
          TodayTile.english => _english(d, a),
        },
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
    // A display-size "٠" reads as a stray dot: nothing yet is "—".
    value: d.quranPages == 0 ? TodayStrings.noTime : arNum(d.quranPages),
    caption: TodayStrings.pagesOfTarget(target),
    done: d.quranPages >= target,
    progress: target > 0 ? d.quranPages / target : null,
    onTap: a.onQuranTap,
    onLongPress: a.onQuranSheet,
    semanticLabel: TodayStrings.quranSemantics(d.quranPages, target),
    semanticHint: state.quranStep > 1
        ? TodayStrings.hintAddPages(state.quranStep)
        : TodayStrings.hintAddPage,
    semanticActions: {
      TodayStrings.actionDecrease: a.onQuranMinus,
      TodayStrings.actionEdit: a.onQuranSheet,
    },
  );

  Widget _outreach(DayLog d, HabitActions a) {
    const target = TodayState.outreachTarget;
    return DsHabitTile(
      key: const ValueKey('tile-outreach'),
      icon: DsIcons.briefcase,
      activeIcon: DsIconsFill.briefcase,
      title: TodayStrings.outreach,
      value: d.outreach == 0 ? TodayStrings.noTime : arNum(d.outreach),
      caption: TodayStrings.outreachOfTarget(target),
      done: d.outreach >= target,
      progress: d.outreach / target,
      onTap: a.onOutreachTap,
      onLongPress: a.onOutreachSheet,
      semanticLabel: TodayStrings.outreachSemantics(d.outreach, target),
      semanticHint: TodayStrings.hintAddOutreach,
      semanticActions: {
        TodayStrings.actionDecrease: ?a.onOutreachMinus,
        TodayStrings.actionEdit: ?a.onOutreachSheet,
      },
    );
  }

  Widget _gym(DayLog d, HabitActions a) => DsHabitTile(
    key: const ValueKey('tile-gym'),
    icon: DsIcons.barbell,
    activeIcon: DsIconsFill.barbell,
    title: TodayStrings.gym,
    value: d.gym
        ? TodayStrings.gymDone
        : (state.gymDay ? TodayStrings.gymToday : TodayStrings.gymRest),
    done: d.gym,
    // A word, not a number: title style (UX audit wave A, a11y).
    textValue: true,
    // Amber means "now" only; a gym day isn't that by itself.
    onTap: a.onGymTap,
    haptic: DsHaptic.log,
    semanticLabel: TodayStrings.gymSemantics(done: d.gym, gymDay: state.gymDay),
  );

  Widget _wake(DayLog d, HabitActions a) {
    final time = TodayFormat.clock(d.wakeAt);
    // "صحيت هلأ" fits the morning; later it would log the wrong time, so
    // the tap asks for it instead.
    final askTime = time == null && state.live && DateTime.now().hour >= wakeNowUntilHour;
    final logNow = time == null && state.live && !askTime;
    return DsHabitTile(
      key: const ValueKey('tile-wake'),
      icon: DsIcons.sun,
      activeIcon: DsIconsFill.sun,
      title: TodayStrings.wake,
      value: time ?? TodayStrings.noTime,
      caption: logNow
          ? TodayStrings.tapToLog
          : (askTime ? TodayStrings.wakeAskTime : (_afterNine(d) ? TodayStrings.wakeGoal : null)),
      done: time != null,
      onTap: logNow ? a.onWakeTap : a.onWakeSheet,
      onLongPress: a.onWakeSheet,
      haptic: logNow ? DsHaptic.log : DsHaptic.selection,
      semanticLabel: TodayStrings.timeSemantics(TodayStrings.wake, time),
      semanticActions: {TodayStrings.actionEdit: a.onWakeSheet},
    );
  }

  /// Plan v3 fixes the wake-up at 09:00: a later time shows the goal,
  /// quietly (still logged, still "done").
  static bool _afterNine(DayLog d) {
    final t = Dates.parseTime(d.wakeAt);
    return t != null && t.hour * 60 + t.minute > 9 * 60 && t.hour < 15;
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

  Widget _tarawih(DayLog d, HabitActions a) {
    final iftar = state.ramadan?.iftar;
    return DsHabitTile(
      key: const ValueKey('tile-tarawih'),
      icon: DsIcons.mosque,
      activeIcon: DsIconsFill.mosque,
      title: RamadanStrings.tarawih,
      value: d.tarawih ? RamadanStrings.tarawihDone : RamadanStrings.tarawihNotYet,
      textValue: true,
      caption: iftar == null ? null : TodayStrings.iftarAt(TodayFormat.shortTime(iftar)),
      done: d.tarawih,
      onTap: a.onTarawihTap,
      haptic: DsHaptic.log,
      semanticLabel: RamadanStrings.tarawihSemantics(done: d.tarawih),
    );
  }

  Widget _focus(DayLog d, HabitActions a) => DsHabitTile(
    key: const ValueKey('tile-focus'),
    icon: DsIcons.target,
    activeIcon: DsIconsFill.target,
    title: TodayStrings.focus,
    value: focusLive ?? (d.focusSessions == 0 ? TodayStrings.noTime : arNum(d.focusSessions)),
    caption: focusLive == null ? TodayStrings.focusOfTarget(state.focusTarget) : null,
    done: d.focusSessions >= state.focusTarget,
    progress: state.focusTarget > 0 ? d.focusSessions / state.focusTarget : null,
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
      done: done >= total,
      progress: total > 0 ? done / total : null,
      onTap: a.onEnglishTap,
      onLongPress: a.onEnglishTap,
      semanticLabel: EnglishStrings.semantics(done, total),
      semanticHint: EnglishStrings.hintOpen,
    );
  }
}
