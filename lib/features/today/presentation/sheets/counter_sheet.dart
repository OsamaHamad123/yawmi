import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';
import '../../../quran/presentation/widgets/khatma_panel.dart';
import '../today_cubit.dart';
import '../today_state.dart';

/// What a counter sheet edits.
enum CounterKind {
  quran(TodayStrings.quranSheetTitle, TodayStrings.quran, [1, 2, 5, 10], 1),
  focus(TodayStrings.focusSheetTitle, TodayStrings.focus, [1, 2, 3, 4], 1),
  outreach(TodayStrings.outreachSheetTitle, TodayStrings.outreach, [1, 2, 3], 1);

  const CounterKind(this.title, this.label, this.jumps, this.step);
  final String title;
  final String label;
  final List<int> jumps;
  final int step;

  int valueOf(DayLog d) => switch (this) {
    quran => d.quranPages,
    focus => d.focusSessions,
    outreach => d.outreach,
  };

  String unit(int n) => switch (this) {
    quran => TodayStrings.pagesUnit(n),
    focus => TodayStrings.sessionsUnit(n),
    outreach => TodayStrings.outreachUnit,
  };
}

/// Counter sheet (UX §4.3.2; English moved to yes/no checks, see
/// english_checks_sheet.dart): big − n + stepper, quick jumps, "تمام".
/// Every change saves at once; "تمام" only closes. Edits the date on screen.
Future<void> showCounterSheet(BuildContext context, TodayCubit cubit, CounterKind kind) =>
    showDsSheet<void>(
      context: context,
      title: kind.title,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: CounterSheet(kind: kind),
      ),
    );

class CounterSheet extends StatelessWidget {
  const CounterSheet({super.key, required this.kind});

  final CounterKind kind;

  void _set(TodayCubit cubit, int value) => switch (kind) {
    CounterKind.quran => cubit.setQuran(value),
    CounterKind.focus => cubit.setFocus(value),
    CounterKind.outreach => cubit.setOutreach(value),
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<TodayCubit>();
    return BlocBuilder<TodayCubit, TodayState>(
      builder: (context, s) {
        final value = kind.valueOf(s.day);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsStepper(
              value: value,
              label: kind.label,
              unit: kind.unit(value),
              step: kind.step,
              onChanged: (v) => _set(cubit, v),
            ),
            SizedBox(height: ds.space.x4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: ds.space.x2,
              runSpacing: ds.space.x2,
              children: [
                for (final j in kind.jumps)
                  DsChip(label: TodayStrings.plus(j), onSelected: (_) => _set(cubit, value + j)),
              ],
            ),
            // F5: where he is in the mushaf, under today's count.
            if (kind == CounterKind.quran && KhatmaPanel.isAvailable) ...[
              SizedBox(height: ds.space.x4),
              const KhatmaPanel(),
            ],
            SizedBox(height: ds.space.x5),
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
