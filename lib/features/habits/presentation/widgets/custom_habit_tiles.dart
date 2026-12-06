import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../today/presentation/widgets/balanced_rows.dart';
import '../custom_habits_cubit.dart';

/// The user's own habits as Today tiles (B12), under the built-in ones.
/// Only the habits due on the shown [date] (weekdays); a yes/no tile flips
/// done, a count tile adds one (long press takes one off). Nothing at all
/// when none is due (they are added from Settings, Today stays short) or
/// when the feature isn't registered (tests).
class CustomHabitTiles extends StatefulWidget {
  const CustomHabitTiles({super.key, required this.date, this.cubit});

  final DateTime date;

  /// Injectable for tests; defaults to `sl<CustomHabitsCubit>()`.
  final CustomHabitsCubit? cubit;

  @override
  State<CustomHabitTiles> createState() => _CustomHabitTilesState();
}

class _CustomHabitTilesState extends State<CustomHabitTiles> {
  CustomHabitsCubit? _cubit;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit;
    if (_cubit == null && sl.isRegistered<CustomHabitsCubit>()) {
      _cubit = sl<CustomHabitsCubit>();
      _owns = true;
    }
    _cubit?.showDate(widget.date);
    if (_owns) unawaited(_cubit!.load());
  }

  @override
  void didUpdateWidget(CustomHabitTiles old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date) _cubit?.showDate(widget.date);
  }

  @override
  void dispose() {
    if (_owns) unawaited(_cubit!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<CustomHabitsCubit, CustomHabitsState>(
      bloc: cubit,
      builder: (context, s) {
        final due = s.dueOnDate;
        if (due.isEmpty) return const SizedBox.shrink();
        final ds = context.ds;
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        final columns = scale > 1.7 ? 1 : (scale > 1.3 ? 2 : 3);
        return Padding(
          padding: EdgeInsets.only(top: ds.space.x2),
          child: BalancedRows(
            columns: columns,
            gap: ds.space.x2,
            children: [
              for (final h in due)
                if (h.target case final target?)
                  DsHabitTile(
                    key: ValueKey('tile-habit-${h.id}'),
                    icon: DsIcons.checkCircle,
                    activeIcon: DsIconsFill.checkCircle,
                    title: h.title,
                    value: HabitsStrings.countValue(s.counts[h.id] ?? 0, target),
                    done: s.doneOnDate.contains(h.id),
                    haptic: DsHaptic.log,
                    onTap: () => unawaited(cubit.addCount(h.id, 1)),
                    onLongPress: () => unawaited(cubit.addCount(h.id, -1)),
                    semanticLabel: HabitsStrings.countSemantics(
                      h.title,
                      s.counts[h.id] ?? 0,
                      target,
                    ),
                    semanticHint: HabitsStrings.hintCount,
                    semanticActions: {
                      HabitsStrings.decrease: () => unawaited(cubit.addCount(h.id, -1)),
                    },
                  )
                else
                  DsHabitTile(
                    key: ValueKey('tile-habit-${h.id}'),
                    icon: DsIcons.checkCircle,
                    activeIcon: DsIconsFill.checkCircle,
                    title: h.title,
                    value: s.doneOnDate.contains(h.id)
                        ? HabitsStrings.tileDone
                        : HabitsStrings.tileNotYet,
                    done: s.doneOnDate.contains(h.id),
                    haptic: DsHaptic.log,
                    onTap: () => unawaited(cubit.toggle(h.id)),
                    semanticLabel: HabitsStrings.semantics(
                      h.title,
                      done: s.doneOnDate.contains(h.id),
                    ),
                    semanticHint: HabitsStrings.hintToggle,
                  ),
            ],
          ),
        );
      },
    );
  }
}
