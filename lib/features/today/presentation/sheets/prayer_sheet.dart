import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/design_system_strings.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../domain/prayer_status.dart';
import '../today_cubit.dart';
import '../widgets/today_format.dart';

/// Long-press on a pill (UX §4.3.4): on time / late / not logged.
/// "Late" is stored in the row (`days.late_prayers`) and synced.
Future<void> showPrayerSheet(BuildContext context, TodayCubit cubit, Prayer prayer) {
  final s = cubit.state;
  final time = s.prayerTimes == null ? '' : TodayFormat.shortTime(s.prayerTimes![prayer]);
  return showDsSheet<void>(
    context: context,
    title: TodayStrings.prayerSheetTitle(TodayFormat.prayer(prayer), time),
    builder: (_) => PrayerSheet(
      status: s.statuses[prayer] ?? PrayerStatus.upcoming,
      onPick: (done, late) => cubit.setPrayer(prayer, done: done, late: late),
    ),
  );
}

class PrayerSheet extends StatelessWidget {
  const PrayerSheet({super.key, required this.status, required this.onPick});

  final PrayerStatus status;
  final Future<void> Function(bool done, bool late) onPick;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    Widget option(String label, IconData icon, bool selected, bool done, bool late) => DsListRow(
      key: ValueKey('prayer-option-$label'),
      leadingIcon: icon,
      title: label,
      trailing: selected
          ? DsIcon(
              DsIconsBold.check,
              size: 20,
              color: ds.colors.primary,
              semanticLabel: DsStrings.done,
            )
          : null,
      onTap: () async {
        DsHaptics.log();
        await onPick(done, late);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        option(
          TodayStrings.prayerOnTime,
          DsIcons.checkCircle,
          status == PrayerStatus.doneOnTime,
          true,
          false,
        ),
        option(
          TodayStrings.prayerLate,
          DsIcons.clockCountdown,
          status == PrayerStatus.doneLate,
          true,
          true,
        ),
        option(TodayStrings.prayerNotLogged, DsIcons.circle, !status.isDone, false, false),
        Padding(
          padding: EdgeInsetsDirectional.only(start: ds.space.x4, top: ds.space.x2),
          child: Text(
            TodayStrings.prayerLateNote,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
        ),
      ],
    );
  }
}
