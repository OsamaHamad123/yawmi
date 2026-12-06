import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/now_suggestion.dart';
import 'today_format.dart';

/// Maps a [NowSuggestion] to the design-system NowCard: one line of
/// context, at most one big action (UX §4.2 NowCard table).
class TodayNowCard extends StatelessWidget {
  const TodayNowCard({
    super.key,
    required this.suggestion,
    required this.now,
    required this.onLogPrayer,
    required this.onWake,
    required this.onWakeOther,
    required this.onGym,
    required this.onSleep,
    this.onShutdown,
    this.onShutdownLater,
    this.onWakeAt,
  });

  /// Confirms a detected wake time ("أيوه، ٦:٤٠"); null hides the guess.
  final ValueChanged<DateTime>? onWakeAt;

  final NowSuggestion suggestion;
  final DateTime now;
  final VoidCallback onLogPrayer;
  final VoidCallback onWake;
  final VoidCallback onWakeOther;
  final VoidCallback onGym;
  final VoidCallback onSleep;

  /// Opens the evening ritual / hides its card for tonight.
  final VoidCallback? onShutdown;
  final VoidCallback? onShutdownLater;

  @override
  Widget build(BuildContext context) => switch (suggestion) {
    NowWake(:final detectedAt?) when onWakeAt != null => DsNowCard(
      title: WakeDetectStrings.question(TodayFormat.shortTime(detectedAt)),
      actionLabel: WakeDetectStrings.confirm(TodayFormat.shortTime(detectedAt)),
      actionIcon: DsIconsBold.check,
      onAction: () => onWakeAt!(detectedAt),
      secondaryLabel: WakeDetectStrings.other,
      onSecondary: onWakeOther,
    ),
    NowWake() => DsNowCard(
      title: TodayStrings.nowWake,
      actionLabel: TodayStrings.nowWakeCta,
      actionIcon: DsIcons.sun,
      onAction: onWake,
      secondaryLabel: TodayStrings.nowWakeOther,
      onSecondary: onWakeOther,
    ),
    NowPrayer(:final window, :final next, :final nextAt) => DsNowCard(
      title: _prayerTitle(TodayFormat.prayer(window.prayer), now.difference(window.start)),
      subtitle: TodayStrings.nowNext(
        TodayFormat.prayer(next),
        TodayStrings.duration(nextAt.difference(now)),
      ),
      actionLabel: TodayStrings.nowPrayerCta(TodayFormat.prayer(window.prayer)),
      actionIcon: DsIconsBold.check,
      onAction: onLogPrayer,
    ),
    NowGym() => DsNowCard(
      title: TodayStrings.nowGym,
      actionLabel: TodayStrings.nowGymCta,
      actionIcon: DsIcons.barbell,
      onAction: onGym,
    ),
    NowShutdown(:final mainTask) => DsNowCard(
      title: RitualStrings.shutdownTitle,
      subtitle: mainTask == null
          ? RitualStrings.shutdownSubtitle
          : RitualStrings.shutdownSubtitleTask(mainTask),
      actionLabel: RitualStrings.shutdownCta,
      actionIcon: DsIcons.moonStars,
      onAction: onShutdown,
      secondaryLabel: RitualStrings.shutdownLater,
      onSecondary: onShutdownLater,
    ),
    NowWindDown(:final targetHour, :final targetMinute) => DsNowCard(
      title: TodayStrings.nowWindDown,
      subtitle: TodayStrings.nowSleepTarget(
        TodayFormat.shortTime(DateTime(2000, 1, 1, targetHour, targetMinute)),
      ),
      actionLabel: TodayStrings.nowSleepCta,
      actionIcon: DsIcons.moon,
      onAction: onSleep,
    ),
    NowSleep() => DsNowCard(
      title: TodayStrings.nowSleep,
      actionLabel: TodayStrings.nowSleepCta,
      actionIcon: DsIcons.moon,
      onAction: onSleep,
    ),
    NowIdle(:final next, :final nextAt, :final allDone) => DsNowCard(
      // Shrinks to one calm line: nothing to press.
      title: allDone ? TodayStrings.nowAllDone : TodayStrings.nowCalm,
      subtitle: TodayStrings.nowNext(
        TodayFormat.prayer(next),
        TodayStrings.duration(nextAt.difference(now)),
      ),
    ),
  };

  static String _prayerTitle(String prayer, Duration since) => since.inMinutes < 1
      ? TodayStrings.nowPrayerJustIn(prayer)
      : TodayStrings.nowPrayerDue(prayer, TodayStrings.duration(since));
}
