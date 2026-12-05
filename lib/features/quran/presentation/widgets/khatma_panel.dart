import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../khatma_cubit.dart';
import '../khatma_state.dart';
import 'set_page_sheet.dart';

/// Compact khatma view (F5): page, %, bar, forecast and "أنا فين؟".
/// Used under the Quran counter sheet on Today and in a Stats card.
///
/// Provides its own [KhatmaCubit] (from `sl`, or [cubit] in tests).
class KhatmaPanel extends StatelessWidget {
  const KhatmaPanel({super.key, this.cubit});

  final KhatmaCubit? cubit;

  /// False when the feature isn't registered (e.g. a widget test of the
  /// host screen): hosts then leave the panel out.
  static bool get isAvailable => sl.isRegistered<KhatmaCubit>();

  @override
  Widget build(BuildContext context) => BlocProvider<KhatmaCubit>(
    create: (_) => (cubit ?? sl<KhatmaCubit>())..load(),
    child: const KhatmaView(),
  );
}

class KhatmaView extends StatelessWidget {
  const KhatmaView({super.key});

  Future<void> _edit(BuildContext context, KhatmaState s) async {
    final cubit = context.read<KhatmaCubit>();
    final page = await showSetPageSheet(context, current: s.progress?.currentPage);
    if (page != null) await cubit.setPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<KhatmaCubit, KhatmaState>(
      builder: (context, s) {
        if (!s.loaded) return const SizedBox.shrink();
        final editButton = DsButton(
          key: const ValueKey('khatma-edit'),
          label: QuranStrings.setPosition,
          icon: DsIcons.pencilSimple,
          variant: DsButtonVariant.ghost,
          size: DsButtonSize.small,
          onPressed: () => _edit(context, s),
        );
        final p = s.progress;
        if (p == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(QuranStrings.notSet, style: ds.type.body.copyWith(color: ds.colors.inkMuted)),
              Align(alignment: AlignmentDirectional.centerStart, child: editButton),
            ],
          );
        }
        final finishBy = s.finishBy;
        final muted = ds.type.caption.copyWith(color: ds.colors.inkMuted);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(QuranStrings.pageOf(p.currentPage), style: ds.type.title)),
                Text(QuranStrings.percent(s.percent), style: ds.type.title),
              ],
            ),
            SizedBox(height: ds.space.x2),
            DsProgressBar(
              value: s.fraction,
              semanticLabel: QuranStrings.khatma,
              semanticValue: QuranStrings.khatmaSemantics(p.currentPage, s.percent),
            ),
            SizedBox(height: ds.space.x2),
            Text(
              finishBy == null
                  ? QuranStrings.noPace
                  : '${QuranStrings.finishBy(finishBy)} · ${QuranStrings.pace(s.pace!)}',
              style: ds.type.body,
            ),
            SizedBox(height: ds.space.x1),
            Text(
              [
                QuranStrings.startedOn(p.khatmaStarted),
                if (p.khatmasDone > 0) QuranStrings.khatmasDone(p.khatmasDone),
              ].join(' · '),
              style: muted,
            ),
            Align(alignment: AlignmentDirectional.centerStart, child: editButton),
          ],
        );
      },
    );
  }
}

/// The khatma as a Stats card.
class KhatmaCard extends StatelessWidget {
  const KhatmaCard({super.key, this.cubit});

  final KhatmaCubit? cubit;

  static bool get isAvailable => KhatmaPanel.isAvailable;

  @override
  Widget build(BuildContext context) => DsCard(
    title: QuranStrings.khatma,
    areaId: 'religion',
    child: KhatmaPanel(cubit: cubit),
  );
}
