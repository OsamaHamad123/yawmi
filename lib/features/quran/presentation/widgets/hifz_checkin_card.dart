import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/hifz_week.dart';
import '../hifz_cubit.dart';

/// Optional hifz card in the Friday check-in (F6): surah, new lines,
/// review week, and the last few weeks. Provides its own [HifzCubit]
/// (from `sl` with [weekStart], or [cubit] in tests).
class HifzCheckinCard extends StatelessWidget {
  const HifzCheckinCard({super.key, required this.weekStart, this.cubit});

  final DateTime weekStart;
  final HifzCubit? cubit;

  /// False when the feature isn't registered (e.g. a widget test of the
  /// check-in): the check-in then leaves the card out.
  static bool get isAvailable => sl.isRegistered<HifzCubit>();

  @override
  Widget build(BuildContext context) => BlocProvider<HifzCubit>(
    create: (_) => (cubit ?? sl<HifzCubit>(param1: weekStart))..load(),
    child: const HifzCheckinView(),
  );
}

class HifzCheckinView extends StatelessWidget {
  const HifzCheckinView({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<HifzCubit>();
    return BlocBuilder<HifzCubit, HifzState>(
      builder: (context, s) {
        final week = s.week;
        return DsCard(
          title: QuranStrings.hifz,
          areaId: 'religion',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                QuranStrings.hifzNote,
                style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
              ),
              DsListRow(
                key: const ValueKey('hifz-surah'),
                title: QuranStrings.surah,
                leadingIcon: DsIcons.bookOpen,
                trailingText: week == null
                    ? QuranStrings.pickSurah
                    : QuranStrings.surahName(week.surah),
                onTap: () async {
                  final picked = await showSurahPicker(context, selected: week?.surah);
                  if (picked != null) await cubit.setSurah(picked);
                },
              ),
              DsToggleTile(
                key: const ValueKey('hifz-review'),
                title: QuranStrings.reviewWeek,
                subtitle: QuranStrings.reviewWeekNote,
                value: week?.reviewWeek ?? false,
                onChanged: (v) => cubit.setReviewWeek(review: v),
              ),
              if (!(week?.reviewWeek ?? false)) ...[
                SizedBox(height: ds.space.x2),
                DsStepper(
                  value: week?.newLines ?? 0,
                  label: QuranStrings.newLines,
                  unit: QuranStrings.newLines,
                  max: HifzWeek.maxNewLines,
                  compact: true,
                  onChanged: cubit.setNewLines,
                ),
              ],
              if (s.history.isNotEmpty) ...[
                SizedBox(height: ds.space.x4),
                Text(
                  QuranStrings.history,
                  style: ds.type.label.copyWith(color: ds.colors.inkMuted),
                ),
                for (final h in s.history)
                  DsListRow(
                    title: QuranStrings.surahName(h.surah),
                    subtitle: QuranStrings.shortDate(h.weekStart),
                    trailingText: h.reviewWeek
                        ? QuranStrings.reviewShort
                        : QuranStrings.linesShort(h.newLines),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The 114 surahs, mushaf order. Returns the surah number, or null.
Future<int?> showSurahPicker(BuildContext context, {int? selected}) => showDsSheet<int>(
  context: context,
  title: QuranStrings.pickSurah,
  builder: (ctx) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var n = 1; n <= QuranStrings.surahs.length; n++)
        DsListRow(
          key: ValueKey('surah-$n'),
          title: QuranStrings.surahLabel(n),
          trailing: n == selected ? const DsIcon(DsIcons.check) : null,
          onTap: () => Navigator.of(ctx).pop(n),
        ),
    ],
  ),
);
