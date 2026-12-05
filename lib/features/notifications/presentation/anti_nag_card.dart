import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/anti_nag.dart';
import 'anti_nag_cubit.dart';

/// "نخففه؟" (02-features L5): shown on Today when a daily reminder was
/// ignored 5 days in a row. Nothing otherwise. [onMove] opens the place
/// where the reminder's time can change (only wind-down has one today).
class AntiNagCard extends StatelessWidget {
  const AntiNagCard({super.key, required this.cubit, required this.onMove});

  final AntiNagCubit cubit;
  final VoidCallback onMove;

  static String reminderName(NagKind k) => switch (k) {
    NagKind.morning => RitualStrings.nagMorning,
    NagKind.evening => RitualStrings.nagEvening,
    NagKind.windDown => RitualStrings.nagWindDown,
  };

  @override
  Widget build(BuildContext context) => BlocBuilder<AntiNagCubit, AntiNagState>(
    bloc: cubit,
    builder: (context, s) {
      final kind = s.kind;
      if (kind == null) return const SizedBox.shrink();
      final ds = context.ds;
      return Padding(
        padding: EdgeInsets.only(bottom: ds.space.x3),
        child: DsCard(
          key: const ValueKey('anti-nag'),
          title: RitualStrings.nagTitle,
          trailing: DsIcon(DsIcons.bellSlash, color: ds.colors.inkMuted),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(RitualStrings.nagBody(reminderName(kind), s.days), style: ds.type.body),
              SizedBox(height: ds.space.x3),
              Wrap(
                spacing: ds.space.x2,
                runSpacing: ds.space.x2,
                children: [
                  DsButton(
                    key: const ValueKey('anti-nag-off'),
                    label: RitualStrings.nagTurnOff,
                    variant: DsButtonVariant.secondary,
                    onPressed: () async {
                      await cubit.turnOff();
                      if (context.mounted) {
                        showDsUndoSnackBar(context, message: RitualStrings.nagTurnedOff);
                      }
                    },
                  ),
                  if (kind == NagKind.windDown)
                    DsButton(
                      key: const ValueKey('anti-nag-move'),
                      label: RitualStrings.nagMove,
                      variant: DsButtonVariant.secondary,
                      onPressed: () {
                        cubit.keep();
                        onMove();
                      },
                    ),
                  DsButton(
                    key: const ValueKey('anti-nag-keep'),
                    label: RitualStrings.nagKeep,
                    variant: DsButtonVariant.ghost,
                    onPressed: cubit.keep,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
