import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/day_log.dart';
import '../../domain/day_ritual.dart';
import 'energy_picker.dart';
import 'ritual_cubit.dart';

/// Opens the evening ritual ("سكّر يومك", 02-features E2) for [cubit].
/// Resolves to what was saved, or null if the sheet was dismissed.
Future<ShutdownAnswers?> showShutdownSheet(BuildContext context, RitualCubit cubit) async {
  final result = await showDsSheet<ShutdownAnswers>(
    context: context,
    title: RitualStrings.sheetTitle,
    builder: (_) => BlocProvider.value(value: cubit, child: const ShutdownSheetBody()),
  );
  await cubit.close();
  return result;
}

/// The sheet's content (exposed for widget tests): one step at a time,
/// every answer optional, ~2 minutes in total.
class ShutdownSheetBody extends StatelessWidget {
  const ShutdownSheetBody({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<RitualCubit, RitualState>(
      builder: (context, s) {
        final cubit = context.read<RitualCubit>();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (cubit.offerCatchUp && s.isFirst) ...[
              DsButton(
                key: const ValueKey('ritual-catch-up'),
                label: CatchUpStrings.fromRitual,
                icon: DsIcons.listChecks,
                variant: DsButtonVariant.secondary,
                expand: true,
                onPressed: () {
                  cubit.requestCatchUp();
                  Navigator.of(context).pop();
                },
              ),
              SizedBox(height: ds.space.x3),
            ],
            Text(
              RitualStrings.stepOf(s.index + 1, s.steps.length),
              style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
            ),
            SizedBox(height: ds.space.x2),
            AnimatedSwitcher(
              duration: context.motionBase,
              child: KeyedSubtree(
                key: ValueKey(s.step),
                child: switch (s.step) {
                  RitualStep.todayDone => _TodayDoneStep(state: s, cubit: cubit),
                  RitualStep.tomorrow => _TomorrowStep(state: s, cubit: cubit),
                  RitualStep.energy => _EnergyStep(state: s, cubit: cubit),
                },
              ),
            ),
            SizedBox(height: ds.space.x4),
            _Footer(state: s, cubit: cubit),
          ],
        );
      },
    );
  }
}

class _TodayDoneStep extends StatelessWidget {
  const _TodayDoneStep({required this.state, required this.cubit});

  final RitualState state;
  final RitualCubit cubit;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(RitualStrings.todayDoneQuestion, style: ds.type.title),
        if (state.todayTask case final task?) ...[
          SizedBox(height: ds.space.x1),
          Text(task, style: ds.type.body.copyWith(color: ds.colors.inkMuted)),
        ],
        SizedBox(height: ds.space.x4),
        Row(
          children: [
            Expanded(
              child: DsButton(
                key: const ValueKey('ritual-done-yes'),
                label: RitualStrings.todayDoneYes,
                icon: DsIconsBold.check,
                size: DsButtonSize.large,
                variant: state.todayDone == true
                    ? DsButtonVariant.primary
                    : DsButtonVariant.secondary,
                haptic: DsHaptic.log,
                onPressed: () => cubit.answerToday(done: true),
              ),
            ),
            SizedBox(width: ds.space.x3),
            Expanded(
              child: DsButton(
                key: const ValueKey('ritual-done-no'),
                label: RitualStrings.todayDoneNo,
                size: DsButtonSize.large,
                variant: state.todayDone == false
                    ? DsButtonVariant.primary
                    : DsButtonVariant.secondary,
                onPressed: () => cubit.answerToday(done: false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TomorrowStep extends StatefulWidget {
  const _TomorrowStep({required this.state, required this.cubit});

  final RitualState state;
  final RitualCubit cubit;

  @override
  State<_TomorrowStep> createState() => _TomorrowStepState();
}

class _TomorrowStepState extends State<_TomorrowStep> {
  late final _controller = TextEditingController(text: widget.state.tomorrowTask);

  @override
  void didUpdateWidget(_TomorrowStep old) {
    super.didUpdateWidget(old);
    // A picked idea replaces the text; typing doesn't fight the cursor.
    final text = widget.state.tomorrowTask;
    if (text != _controller.text) {
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(RitualStrings.tomorrowQuestion, style: ds.type.title),
        SizedBox(height: ds.space.x3),
        TextField(
          key: const ValueKey('ritual-tomorrow-field'),
          controller: _controller,
          maxLength: DayLog.mainTaskMaxLength,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: RitualStrings.tomorrowHint, counterText: ''),
          onChanged: widget.cubit.setTomorrow,
          onSubmitted: (_) => widget.cubit.next(),
        ),
        SizedBox(height: ds.space.x4),
        Text(
          RitualStrings.whenQuestion,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x2),
        Wrap(
          spacing: ds.space.x2,
          runSpacing: ds.space.x2,
          children: [
            for (final slot in MainTaskSlot.values)
              DsChip(
                key: ValueKey('ritual-slot-${slot.wire}'),
                label: _slotLabel(slot),
                selected: s.tomorrowSlot == slot,
                onSelected: (_) => widget.cubit.setSlot(slot),
              ),
          ],
        ),
        if (s.ideas.isNotEmpty) ...[
          SizedBox(height: ds.space.x4),
          Text(
            RitualStrings.fromThisWeek,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x2),
          Wrap(
            spacing: ds.space.x2,
            runSpacing: ds.space.x2,
            children: [
              for (final idea in s.ideas)
                DsChip(
                  label: idea,
                  selected: s.tomorrowTask == idea,
                  onSelected: (_) => widget.cubit.pickIdea(idea),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

String _slotLabel(MainTaskSlot slot) => switch (slot) {
  MainTaskSlot.afterFajr => RitualStrings.slotAfterFajr,
  MainTaskSlot.morning => RitualStrings.slotMorning,
  MainTaskSlot.afterDhuhr => RitualStrings.slotAfterDhuhr,
  MainTaskSlot.afterAsr => RitualStrings.slotAfterAsr,
  MainTaskSlot.afterMaghrib => RitualStrings.slotAfterMaghrib,
};

class _EnergyStep extends StatefulWidget {
  const _EnergyStep({required this.state, required this.cubit});

  final RitualState state;
  final RitualCubit cubit;

  @override
  State<_EnergyStep> createState() => _EnergyStepState();
}

class _EnergyStepState extends State<_EnergyStep> {
  late final _note = TextEditingController(text: widget.state.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final state = widget.state;
    final cubit = widget.cubit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(RitualStrings.energyQuestion, style: ds.type.title),
        Text(
          RitualStrings.energyOptional,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x3),
        EnergyPicker(value: state.energy, onChanged: cubit.setEnergy),
        SizedBox(height: ds.space.x4),
        // The day's note moved here from Today (UX audit wave B): the
        // evening is when there is something to say about the day.
        TextField(
          key: const ValueKey('ritual-note-field'),
          controller: _note,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: TodayStrings.ritualNoteHint),
          onChanged: cubit.setNote,
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.cubit});

  final RitualState state;
  final RitualCubit cubit;

  Future<void> _finish(BuildContext context) async {
    final saved = await cubit.finish();
    if (saved != null && context.mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = state;
    // Step 1 is answered by its two buttons; it only needs "skip".
    final primary = s.isLast
        ? DsButton(
            key: const ValueKey('ritual-finish'),
            label: RitualStrings.finish,
            icon: DsIconsBold.check,
            size: DsButtonSize.large,
            expand: true,
            loading: s.saving,
            haptic: DsHaptic.success,
            onPressed: () => _finish(context),
          )
        : DsButton(
            key: const ValueKey('ritual-next'),
            label: s.step == RitualStep.todayDone ? RitualStrings.skip : RitualStrings.next,
            size: DsButtonSize.large,
            expand: true,
            variant: s.step == RitualStep.todayDone
                ? DsButtonVariant.ghost
                : DsButtonVariant.primary,
            onPressed: cubit.next,
          );
    return Row(
      children: [
        if (!s.isFirst) ...[
          DsButton(
            key: const ValueKey('ritual-back'),
            label: RitualStrings.back,
            variant: DsButtonVariant.ghost,
            onPressed: cubit.back,
          ),
          SizedBox(width: ds.space.x2),
        ],
        Expanded(child: primary),
      ],
    );
  }
}
