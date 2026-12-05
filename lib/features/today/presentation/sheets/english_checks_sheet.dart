import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/english_check.dart';
import '../today_cubit.dart';
import '../today_state.dart';

/// K2: the English plan's daily blocks as 3 yes/no rows (replaces the
/// minutes stepper). Each tap saves at once; "تمام" only closes.
/// Edits [on] (default: the date on screen).
Future<void> showEnglishChecksSheet(BuildContext context, TodayCubit cubit, {DateTime? on}) =>
    showDsSheet<void>(
      context: context,
      title: EnglishStrings.sheetTitle,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: EnglishChecksSheet(on: on),
      ),
    );

class EnglishChecksSheet extends StatelessWidget {
  const EnglishChecksSheet({super.key, this.on});

  final DateTime? on;

  static String label(EnglishCheck c) => switch (c) {
    EnglishCheck.shadowing => EnglishStrings.shadowing,
    EnglishCheck.roleplay => EnglishStrings.roleplay,
    EnglishCheck.writing => EnglishStrings.writing,
  };

  static String hint(EnglishCheck c) => switch (c) {
    EnglishCheck.shadowing => EnglishStrings.shadowingHint,
    EnglishCheck.roleplay => EnglishStrings.roleplayHint,
    EnglishCheck.writing => EnglishStrings.writingHint,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<TodayCubit>();
    return BlocBuilder<TodayCubit, TodayState>(
      builder: (context, _) {
        final done = cubit.dayOn(on ?? cubit.state.date).englishChecks.toSet();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in EnglishCheck.values)
              _CheckRow(
                key: ValueKey('english-check-${c.id}'),
                title: label(c),
                subtitle: hint(c),
                done: done.contains(c.id),
                onTap: () => cubit.toggleEnglishCheck(c, on: on),
              ),
            SizedBox(height: ds.space.x4),
            DsButton(
              label: TodayStrings.done,
              expand: true,
              size: DsButtonSize.large,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.colors;
    return Semantics(
      button: true,
      toggled: done,
      label: EnglishStrings.checkSemantics(title, done: done),
      excludeSemantics: true,
      child: DsListRow(
        title: title,
        subtitle: subtitle,
        leading: DsIcon(
          done ? DsIconsFill.checkCircle : DsIcons.circle,
          size: 28,
          color: done ? c.primary : c.inkMuted,
        ),
        trailingText: done ? EnglishStrings.doneMark : EnglishStrings.notYet,
        onTap: () {
          // Ticking is a log (light impact); unticking a correction.
          if (done) {
            DsHaptics.selection();
          } else {
            DsHaptics.log();
          }
          onTap();
        },
      ),
    );
  }
}
