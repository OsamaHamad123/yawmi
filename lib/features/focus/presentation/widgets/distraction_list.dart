import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../focus_cubit.dart';

/// E3: what was written during sessions, to deal with in the break.
/// Copy (to paste into a task / notes) or clear.
class DistractionList extends StatelessWidget {
  const DistractionList({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<FocusCubit>();
    return DsCard(
      key: const ValueKey('focus-distractions'),
      title: FocusStrings.distractionsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final l in lines)
            Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space.x1),
              child: Text('• $l', style: ds.type.body),
            ),
          SizedBox(height: ds.space.x3),
          Row(
            children: [
              Expanded(
                child: DsButton(
                  label: FocusStrings.copy,
                  variant: DsButtonVariant.secondary,
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: lines.join('\n')),
                    );
                    if (context.mounted) {
                      showDsUndoSnackBar(context, message: FocusStrings.copied);
                    }
                  },
                ),
              ),
              SizedBox(width: ds.space.x2),
              Expanded(
                child: DsButton(
                  key: const ValueKey('focus-distractions-clear'),
                  label: FocusStrings.clear,
                  variant: DsButtonVariant.ghost,
                  onPressed: () async {
                    final before = [...lines];
                    await cubit.clearDistractions();
                    if (!context.mounted) return;
                    showDsUndoSnackBar(
                      context,
                      message: FocusStrings.cleared,
                      onUndo: () async {
                        for (final l in before) {
                          await cubit.addDistraction(l);
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
