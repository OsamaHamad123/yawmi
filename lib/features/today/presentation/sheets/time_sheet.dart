import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';
import '../today_cubit.dart';

/// Time sheet for wake / sleep (UX §4.3.3): quick picks first ("هلأ",
/// "قبل ١٥ د", "قبل ساعة"), then a picker, then "امسح".
///
/// On the live day the quick picks follow the logical-day rule (sleep
/// before 05:00 goes on last night). On a past day only the picker and
/// "امسح" make sense, and they edit that day.
Future<void> showTimeSheet(BuildContext context, TodayCubit cubit, {required bool sleep}) =>
    showDsSheet<void>(
      context: context,
      title: sleep ? TodayStrings.sleepSheetTitle : TodayStrings.wakeSheetTitle,
      builder: (_) => TimeSheet(cubit: cubit, sleep: sleep),
    );

class TimeSheet extends StatelessWidget {
  const TimeSheet({super.key, required this.cubit, required this.sleep});

  final TodayCubit cubit;
  final bool sleep;

  /// The date an "N minutes ago" pick belongs to.
  DateTime _dateFor(DateTime t) => sleep ? Dates.logicalDate(t) : Dates.dateOnly(t);

  Future<void> _ago(BuildContext context, int minutes) async {
    final t = cubit.now().subtract(Duration(minutes: minutes));
    final key = Dates.timeKey(t);
    if (sleep) {
      await cubit.setSleepRaw(key, on: _dateFor(t));
    } else {
      await cubit.setWakeRaw(key, on: _dateFor(t));
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _pick(BuildContext context) async {
    final current = Dates.parseTime(sleep ? cubit.state.day.sleepAt : cubit.state.day.wakeAt);
    final now = cubit.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current?.hour ?? now.hour,
        minute: current?.minute ?? now.minute,
      ),
    );
    if (picked == null) return;
    if (sleep) {
      await cubit.setSleepAt(picked.hour, picked.minute);
    } else {
      await cubit.setWakeAt(picked.hour, picked.minute);
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _clear(BuildContext context) async {
    if (sleep) {
      await cubit.setSleepRaw(null);
    } else {
      await cubit.setWakeRaw(null);
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final live = cubit.state.live;
    final showHint = sleep && cubit.now().hour < Dates.logicalDayStartHour;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (live)
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              DsChip(
                label: sleep ? TodayStrings.timeNowSleep : TodayStrings.timeNowWake,
                onSelected: (_) => _ago(context, 0),
              ),
              DsChip(label: TodayStrings.time15, onSelected: (_) => _ago(context, 15)),
              DsChip(label: TodayStrings.time60, onSelected: (_) => _ago(context, 60)),
            ],
          ),
        if (showHint && live)
          Padding(
            padding: EdgeInsets.only(top: ds.space.x3),
            child: Text(
              TodayStrings.sleepLogicalDay,
              style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
            ),
          ),
        SizedBox(height: ds.space.x4),
        Row(
          children: [
            DsButton(
              label: TodayStrings.timeClear,
              variant: DsButtonVariant.secondary,
              onPressed: () => _clear(context),
            ),
            SizedBox(width: ds.space.x3),
            Expanded(
              child: DsButton(
                label: TodayStrings.timePick,
                icon: DsIcons.clock,
                expand: true,
                onPressed: () => _pick(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
