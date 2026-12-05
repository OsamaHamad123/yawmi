import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../roadmap/presentation/widgets/plan_item_row.dart';
import '../../domain/weekly_checkin.dart';
import '../widgets/review_card.dart';
import 'checkin_cubit.dart';
import 'checkin_state.dart';

class _StepTitle extends StatelessWidget {
  const _StepTitle(this.title, {this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: ds.space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: ds.type.headline)),
          if (note != null) ...[
            SizedBox(height: ds.space.x1),
            Text(note!, style: ds.type.body.copyWith(color: ds.colors.inkMuted)),
          ],
        ],
      ),
    );
  }
}

/// Step 1: the week in numbers, filled from the daily logs.
class NumbersStep extends StatelessWidget {
  const NumbersStep({super.key, required this.checkin});

  final WeeklyCheckin checkin;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = checkin.stats;
    final avg = s.averageBedtime;
    final rows = [
      (
        DsIcons.mosque,
        WeekStrings.rowPrayers,
        WeekStrings.prayersOnTime(s.prayersDone, s.prayersPossible),
      ),
      (DsIcons.bookOpen, WeekStrings.rowQuran, WeekStrings.quranLine(s.quranPages, s.quranDays)),
      (DsIcons.barbell, WeekStrings.rowGym, WeekStrings.gymLine(s.gymSessions)),
      (
        DsIcons.bed,
        WeekStrings.rowSleep,
        avg == null ? WeekStrings.sleepNone : WeekStrings.sleepAvg(WeeklyCheckin.formatClock(avg)),
      ),
      if (checkin.itemsTotal > 0)
        (
          DsIcons.listChecks,
          WeekStrings.rowItems,
          WeekStrings.itemsLine(checkin.itemsDone, checkin.itemsTotal),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepTitle(WeekStrings.step1Title, note: WeekStrings.step1Note),
        DsCard(
          padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x2),
          child: Column(
            children: [
              for (final (icon, label, value) in rows)
                DsListRow(title: label, subtitle: value, leadingIcon: icon),
            ],
          ),
        ),
      ],
    );
  }
}

/// Step 2: what went well (+ one-tap suggestions from the numbers).
class WinsStep extends StatelessWidget {
  const WinsStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    final suggestions = state.winSuggestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepTitle(WeekStrings.step2Title),
        SyncedTextField(
          value: state.checkin!.wins,
          hint: WeekStrings.winsHint,
          onChanged: cubit.setWins,
        ),
        if (suggestions.isNotEmpty) ...[
          SizedBox(height: ds.space.x4),
          Text(WeekStrings.suggestions, style: ds.type.label.copyWith(color: ds.colors.inkMuted)),
          SizedBox(height: ds.space.x2),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final s in suggestions)
                DsChip(
                  label: s,
                  icon: DsIcons.plus,
                  selected: state.checkin!.wins.contains(s),
                  onSelected: (_) => cubit.addWin(s),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Step 3: what got in the way (quick tags + a line).
class ObstaclesStep extends StatelessWidget {
  const ObstaclesStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    final c = state.checkin!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepTitle(WeekStrings.step3Title),
        Wrap(
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (final tag in WeekStrings.obstacleChips)
              DsChip(
                label: tag,
                selected: c.obstacleTags.contains(tag),
                onSelected: (_) => cubit.toggleObstacleTag(tag),
              ),
          ],
        ),
        SizedBox(height: ds.space.x4),
        SyncedTextField(
          value: c.obstacles,
          hint: WeekStrings.obstaclesHint,
          onChanged: cubit.setObstacles,
        ),
      ],
    );
  }
}

/// Step 4: pick 1–3 of next week's items; Claude's review if it exists.
class FocusStep extends StatelessWidget {
  const FocusStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    final picks = state.checkin!.focus;
    final full = picks.length >= CheckinState.maxFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepTitle(WeekStrings.step4Title, note: WeekStrings.step4Note),
        if (state.focusOptions.isEmpty)
          Text(WeekStrings.noFocusOptions, style: ds.type.body.copyWith(color: ds.colors.inkMuted)),
        for (final o in state.focusOptions)
          Padding(
            padding: EdgeInsetsDirectional.only(bottom: ds.space.x2),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: DsChip(
                label: planDigits(o.title),
                areaId: o.areaId,
                selected: picks.contains(o.title),
                enabled: picks.contains(o.title) || !full,
                onSelected: (_) => cubit.toggleFocus(o.title),
              ),
            ),
          ),
        if (state.claudeReview != null) ...[
          SizedBox(height: ds.space.x4),
          DsCard(
            title: WeekStrings.claudeReviewTitle,
            trailing: DsIcon(DsIcons.sparkle, color: ds.colors.primary),
            child: ReviewBody(review: state.claudeReview!),
          ),
        ],
      ],
    );
  }
}

/// A multi-line field whose text follows the cubit (a suggestion tap
/// appends a line) without fighting the cursor while typing.
class SyncedTextField extends StatefulWidget {
  const SyncedTextField({
    super.key,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  final String value;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SyncedTextField> createState() => _SyncedTextFieldState();
}

class _SyncedTextFieldState extends State<SyncedTextField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(SyncedTextField old) {
    super.didUpdateWidget(old);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    minLines: 3,
    maxLines: 6,
    textInputAction: TextInputAction.newline,
    decoration: InputDecoration(hintText: widget.hint),
    onChanged: widget.onChanged,
  );
}
