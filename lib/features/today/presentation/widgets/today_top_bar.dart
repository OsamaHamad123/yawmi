import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_mode.dart';
import '../sheets/day_mode_sheet.dart';
import 'today_format.dart';

/// Date + week line, prev/next day, the sprout mark and the account icon
/// (settings live behind it, UX §4.2 TopBar).
class TodayTopBar extends StatelessWidget {
  const TodayTopBar({
    super.key,
    required this.date,
    required this.canGoNext,
    required this.programStarted,
    required this.week,
    required this.phase,
    required this.onPrevious,
    required this.onNext,
    required this.onAccount,
    this.hijri,
    this.dayMode = DayMode.normal,
    this.onDayMode,
  });

  final DateTime date;
  final bool canGoNext;
  final bool programStarted;
  final int week;
  final int phase;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onAccount;

  /// Formatted Hijri date (F3), shown before the week line; null = hidden.
  final String? hijri;

  /// The kind of day on screen; its button (next to the account icon)
  /// opens the sheet ([onDayMode]; null = no button). A non-normal day adds
  /// one caption line under the bar saying what it changes.
  final DayMode dayMode;
  final VoidCallback? onDayMode;

  String _program() =>
      programStarted ? TodayStrings.weekPhase(week, phase) : TodayStrings.beforeStart;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    // Above 160% text the secondary line goes (UX §9.4).
    final big = MediaQuery.textScalerOf(context).scale(10) / 10 > 1.6;
    final bar = Row(
      children: [
        const DaabMark(size: 28, semanticLabel: null),
        SizedBox(width: ds.space.x1),
        // LTR glyphs, mirrored by RTL: "previous" points right (= the past
        // in Arabic), "next" points left.
        DsIconButton(
          icon: DsIcons.caretLeft,
          semanticLabel: TodayStrings.previousDay,
          onPressed: onPrevious,
          haptic: DsHaptic.selection,
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(TodayFormat.longDate(date), textAlign: TextAlign.center, style: ds.type.title),
                // Hijri date and program week on their own lines: one joined
                // line wrapped mid-phrase on phones (a lone "٢" on line 2).
                if (!big)
                  for (final line in [?hijri, _program()])
                    Text(
                      line,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                    ),
              ],
            ),
          ),
        ),
        DsIconButton(
          icon: DsIcons.caretRight,
          semanticLabel: TodayStrings.nextDay,
          onPressed: canGoNext ? onNext : null,
          haptic: DsHaptic.selection,
        ),
        if (onDayMode case final onMode?)
          DsIconButton(
            key: const ValueKey('day-mode-chip'),
            icon: DayModeText.icon(dayMode),
            semanticLabel: TodayStrings.dayModeSemantics(DayModeText.label(dayMode)),
            selected: dayMode != DayMode.normal,
            onPressed: onMode,
            haptic: DsHaptic.selection,
          ),
        DsIconButton(
          icon: DsIcons.userCircle,
          semanticLabel: TodayStrings.account,
          onPressed: onAccount,
          iconSize: 28,
        ),
      ],
    );
    if (onDayMode == null || dayMode == DayMode.normal) return bar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        Text(
          '${DayModeText.label(dayMode)} · ${DayModeText.hint(dayMode)}',
          key: const ValueKey('day-mode-hint'),
          textAlign: TextAlign.center,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
      ],
    );
  }
}

/// "عم تعدّل يوم الجمعة ٤ ديسمبر  [ارجع لليوم]": stops logging on the wrong
/// day by accident.
class PastDayBanner extends StatelessWidget {
  const PastDayBanner({super.key, required this.date, required this.onBack});

  final DateTime date;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: EdgeInsetsDirectional.only(start: ds.space.x4, end: ds.space.x1),
        decoration: BoxDecoration(color: ds.colors.surface2, borderRadius: ds.radii.cardBorder),
        child: Row(
          children: [
            Expanded(
              child: Text(
                TodayStrings.editingPast(TodayFormat.pastDay(date)),
                style: ds.type.label,
              ),
            ),
            DsButton(
              label: TodayStrings.backToToday,
              onPressed: onBack,
              variant: DsButtonVariant.ghost,
              size: DsButtonSize.small,
            ),
          ],
        ),
      ),
    );
  }
}
