import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/program/areas_repository.dart';
import '../../../../core/program/program_calendar.dart';
import '../../../../core/utils/dates.dart';
import '../../../profile/domain/profile_repository.dart';
import '../../domain/tasks_repository.dart';
import '../../domain/week_plan.dart';
import 'add_task_sheet.dart';

/// The (+) → "مهمة" handler. Runs on the shell's context (no Week cubit
/// there), so it talks to the repositories directly; a live Week tab picks
/// the new task up through [TasksRepository.changes].
Future<void> quickAddTask(
  BuildContext context, {
  required TasksRepository tasks,
  required ProfileRepository profile,
  required AreasRepository areas,
  DateTime Function() today = Dates.today,
}) async {
  final pos = WeekPosition.of(ProgramCalendar(profile.current().programStart), today());
  final active = WeekPlan.activeAreas(areas.cached(), pos.phase);
  final result = await showAddTaskSheet(context, active);
  if (result == null) return;
  await tasks.add(weekStart: pos.weekStart, title: result.title, areaId: result.areaId);
  if (context.mounted) showDsUndoSnackBar(context, message: WeekStrings.taskAdded);
}
