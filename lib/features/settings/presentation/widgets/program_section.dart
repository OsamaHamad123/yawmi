import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../settings_cubit.dart';
import 'settings_tile.dart';

class ProgramSection extends StatelessWidget {
  const ProgramSection({super.key, required this.programStart});

  final DateTime programStart;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final picked = await showDatePicker(
      context: context,
      initialDate: programStart,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) await cubit.setProgramStart(picked);
  }

  @override
  Widget build(BuildContext context) => SectionCard(
        title: SettingsStrings.programSection,
        child: SettingsTile(
          icon: Icons.flag_outlined,
          title: SettingsStrings.programStart,
          // MaterialLocalizations already knows Arabic month names.
          subtitle: MaterialLocalizations.of(context).formatFullDate(programStart),
          trailing: const Icon(Icons.edit_calendar_outlined),
          onTap: () => _pick(context),
        ),
      );
}
