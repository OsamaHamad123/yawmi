import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';

/// Sets a main task for today or tomorrow (H2: "حطها مهمة النهارده").
typedef SetMainTask = Future<void> Function(String task, DateTime day);

/// "خلّيها المهمة الأساسية": today or tomorrow. Used from a plan item so the
/// week's plan turns into one concrete thing on a day, not a tick on Friday.
Future<void> showMakeMainTaskSheet(
  BuildContext context, {
  required String task,
  required SetMainTask setMainTask,
  DateTime Function() now = DateTime.now,
}) async {
  final today = Dates.logicalDate(now());
  final day = await showDsSheet<DateTime>(
    context: context,
    title: RitualStrings.makeMainTaskTitle,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(bottom: context.ds.space.x2),
          child: Text(
            task,
            style: context.ds.type.body.copyWith(color: context.ds.colors.inkMuted),
          ),
        ),
        DsListRow(
          key: const ValueKey('main-task-today'),
          leadingIcon: DsIcons.sun,
          title: RitualStrings.makeMainTaskToday,
          onTap: () => Navigator.of(context).pop(today),
        ),
        DsListRow(
          key: const ValueKey('main-task-tomorrow'),
          leadingIcon: DsIcons.moon,
          title: RitualStrings.makeMainTaskTomorrow,
          onTap: () => Navigator.of(context).pop(Dates.addDays(today, 1)),
        ),
      ],
    ),
  );
  if (day == null) return;
  await setMainTask(task, day);
  if (!context.mounted) return;
  showDsUndoSnackBar(
    context,
    message: Dates.key(day) == Dates.key(today)
        ? RitualStrings.madeMainTaskToday
        : RitualStrings.madeMainTaskTomorrow,
  );
}
