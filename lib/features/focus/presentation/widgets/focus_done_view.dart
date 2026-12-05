import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import 'distraction_list.dart';

/// After a session: it was counted, take the plan's 10-minute break, and
/// here is what you wrote on the distraction sheet.
class FocusDoneView extends StatelessWidget {
  const FocusDoneView({super.key, required this.state});

  final FocusState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return ListView(
      padding: EdgeInsetsDirectional.all(ds.space.screen),
      children: [
        SizedBox(height: ds.space.x6),
        Center(
          child: DsIcon(DsIconsFill.checkCircle, size: 72, color: c.primary),
        ),
        SizedBox(height: ds.space.x4),
        Text(
          FocusStrings.doneTitle,
          textAlign: TextAlign.center,
          style: ds.type.headline,
        ),
        SizedBox(height: ds.space.x2),
        Text(
          FocusStrings.doneBody(state.sessionsToday),
          key: const ValueKey('focus-done-count'),
          textAlign: TextAlign.center,
          style: ds.type.bodyL,
        ),
        SizedBox(height: ds.space.x2),
        Text(
          FocusStrings.breakHint,
          textAlign: TextAlign.center,
          style: ds.type.body.copyWith(color: c.inkMuted),
        ),
        SizedBox(height: ds.space.x6),
        DsButton(
          key: const ValueKey('focus-new'),
          label: FocusStrings.newSession,
          size: DsButtonSize.large,
          expand: true,
          onPressed: context.read<FocusCubit>().newSession,
        ),
        if (state.distractions.isNotEmpty) ...[
          SizedBox(height: ds.space.x6),
          DistractionList(lines: state.distractions),
        ],
      ],
    );
  }
}
