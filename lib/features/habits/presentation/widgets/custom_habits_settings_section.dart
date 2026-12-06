import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../settings/presentation/widgets/settings_group.dart';
import '../../domain/custom_habit.dart';
import '../custom_habits_cubit.dart';
import 'habit_edit_sheet.dart';

/// Settings → "عاداتي": add (up to 5), edit (title, days, target) or
/// remove custom habits.
/// Renders nothing when the feature isn't registered (tests).
class CustomHabitsSettingsSection extends StatelessWidget {
  const CustomHabitsSettingsSection({super.key, this.cubit});

  /// Injectable for tests; defaults to a fresh `sl<CustomHabitsCubit>()`.
  final CustomHabitsCubit Function()? cubit;

  @override
  Widget build(BuildContext context) {
    final create =
        cubit ?? (sl.isRegistered<CustomHabitsCubit>() ? sl.get<CustomHabitsCubit> : null);
    if (create == null) return const SizedBox.shrink();
    return BlocProvider<CustomHabitsCubit>(
      create: (_) {
        final c = create();
        unawaited(c.load());
        return c;
      },
      child: const _Section(),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section();

  Future<void> _add(BuildContext context, CustomHabitsState s) async {
    final cubit = context.read<CustomHabitsCubit>();
    final edit = await showHabitEditSheet(context, taken: [for (final h in s.habits) h.title]);
    final title = edit?.title;
    if (edit == null || title == null) return;
    final result = await cubit.add(title, weekdays: edit.weekdays, target: edit.target);
    if (result == HabitEditResult.full && context.mounted) {
      showDsUndoSnackBar(context, message: HabitsStrings.full);
    }
  }

  Future<void> _edit(BuildContext context, CustomHabit habit) async {
    final cubit = context.read<CustomHabitsCubit>();
    final id = habit.id;
    final edit = await showHabitEditSheet(
      context,
      current: habit.title,
      weekdays: habit.weekdays,
      target: habit.target,
    );
    if (edit == null) return;
    if (edit.remove) {
      final removed = await cubit.archive(id);
      if (removed != null && context.mounted) {
        showDsUndoSnackBar(
          context,
          message: HabitsStrings.removed,
          onUndo: () => unawaited(cubit.restore(removed)),
        );
      }
    } else if (edit.title case final t?) {
      await cubit.rename(
        id,
        t,
        weekdays: edit.weekdays,
        target: edit.target,
        clearTarget: edit.target == null,
      );
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CustomHabitsCubit, CustomHabitsState>(
    builder: (context, s) => SettingsGroup(
      title: HabitsStrings.sectionTitle,
      children: [
        for (final h in s.habits)
          SettingsRow(
            key: ValueKey('settings-habit-${h.id}'),
            title: h.title,
            subtitle: h.hasSchedule ? HabitsStrings.scheduleSummary(h.weekdays, h.target) : null,
            icon: DsIcons.checkCircle,
            onTap: () => unawaited(_edit(context, h)),
          ),
        if (s.canAdd)
          SettingsRow(
            key: const ValueKey('settings-habit-add'),
            title: HabitsStrings.add,
            subtitle: s.habits.isEmpty ? HabitsStrings.sectionHint : null,
            icon: DsIcons.plus,
            onTap: () => unawaited(_add(context, s)),
          )
        else
          const SettingsRow(title: HabitsStrings.full, icon: DsIcons.listChecks),
      ],
    ),
  );
}
