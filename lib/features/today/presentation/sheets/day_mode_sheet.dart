import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_mode.dart';

/// Labels, hints and icons of [DayMode] (one place for the chip and sheet).
abstract final class DayModeText {
  static String label(DayMode m) => switch (m) {
    DayMode.normal => TodayStrings.dayModeNormal,
    DayMode.light => TodayStrings.dayModeLight,
    DayMode.travel => TodayStrings.dayModeTravel,
    DayMode.sick => TodayStrings.dayModeSick,
    DayMode.off => TodayStrings.dayModeOff,
  };

  static String hint(DayMode m) => switch (m) {
    DayMode.normal => TodayStrings.dayModeNormalHint,
    DayMode.light => TodayStrings.dayModeLightHint,
    DayMode.travel => TodayStrings.dayModeTravelHint,
    DayMode.sick => TodayStrings.dayModeSickHint,
    DayMode.off => TodayStrings.dayModeOffHint,
  };

  static IconData icon(DayMode m) => switch (m) {
    DayMode.normal => DsIcons.sun,
    DayMode.light => DsIcons.leaf,
    DayMode.travel => DsIcons.mapPin,
    DayMode.sick => DsIcons.heartbeat,
    DayMode.off => DsIcons.bed,
  };
}

/// "شو نوع اليوم؟": one row per mode with what it changes; a tap picks it
/// and closes. Resolves to the picked mode, or null if dismissed.
Future<DayMode?> showDayModeSheet(BuildContext context, {required DayMode current}) =>
    showDsSheet<DayMode>(
      context: context,
      title: TodayStrings.dayModeTitle,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in DayMode.values)
            DsListRow(
              key: ValueKey('day-mode-${m.name}'),
              leadingIcon: DayModeText.icon(m),
              title: DayModeText.label(m),
              subtitle: DayModeText.hint(m),
              trailing: m == current
                  ? DsIcon(DsIconsBold.check, size: 20, color: context.ds.colors.primary)
                  : null,
              onTap: () => Navigator.of(context).pop(m),
            ),
        ],
      ),
    );
