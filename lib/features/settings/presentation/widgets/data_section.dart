import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/sync/sync_queue.dart';
import '../settings_cubit.dart';
import '../sync_cubit.dart';
import 'settings_group.dart';

/// Export + sync health: pending writes, and writes the server rejected
/// (dead letters) with retry / discard, so nothing fails silently.
class DataSection extends StatelessWidget {
  const DataSection({super.key, required this.exporting});

  final bool exporting;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<SyncSectionCubit, SyncSectionState>(
      builder: (context, sync) {
        final syncCubit = context.read<SyncSectionCubit>();
        return SettingsGroup(
          title: SettingsStrings.dataSection,
          children: [
            DsListRow(
              title: SettingsStrings.exportCsv,
              subtitle: SettingsStrings.exportHint,
              leadingIcon: DsIcons.export,
              onTap: exporting ? null : context.read<SettingsCubit>().export,
              trailing: exporting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : DsIcon(DsIcons.caretRight, size: 16, color: ds.colors.inkMuted),
            ),
            DsListRow(
              title: SettingsStrings.syncSection,
              subtitle: sync.pending > 0
                  ? SettingsStrings.pendingWrites(sync.pending)
                  : SettingsStrings.syncAllGood,
              leadingIcon: sync.pending > 0 ? DsIcons.cloudArrowUp : DsIcons.cloudCheck,
              trailing: DsButton(
                label: SettingsStrings.syncNow,
                variant: DsButtonVariant.ghost,
                size: DsButtonSize.small,
                loading: sync.flushing,
                onPressed: () => unawaited(syncCubit.syncNow()),
              ),
            ),
            if (sync.deadLetters.isNotEmpty) ...[
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.x4, ds.space.x2, ds.space.x4, 0,
                ),
                child: Text(
                  SettingsStrings.deadLettersTitle,
                  style: ds.type.label.copyWith(color: ds.colors.warning),
                ),
              ),
              for (final d in sync.deadLetters) _DeadLetterRow(letter: d),
            ],
          ],
        );
      },
    );
  }
}

class _DeadLetterRow extends StatelessWidget {
  const _DeadLetterRow({required this.letter});

  final DeadLetter letter;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<SyncSectionCubit>();
    final when = letter.failedAt.toLocal();
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4, vertical: ds.space.x1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            SettingsStrings.deadLetterTitle(letter.table, letter.action == SyncAction.delete),
            style: ds.type.body,
          ),
          Text(
            arNum('${when.day}/${when.month} ${when.hour}:${when.minute.toString().padLeft(2, '0')}'),
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          Wrap(
            spacing: ds.space.x2,
            children: [
              DsButton(
                label: SettingsStrings.retry,
                icon: DsIcons.arrowClockwise,
                variant: DsButtonVariant.secondary,
                size: DsButtonSize.small,
                onPressed: () => unawaited(cubit.retry(letter.id)),
              ),
              DsButton(
                label: SettingsStrings.discard,
                icon: DsIcons.trash,
                variant: DsButtonVariant.ghost,
                size: DsButtonSize.small,
                onPressed: () {
                  unawaited(cubit.discard(letter.id));
                  showDsUndoSnackBar(context, message: SettingsStrings.discarded);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
