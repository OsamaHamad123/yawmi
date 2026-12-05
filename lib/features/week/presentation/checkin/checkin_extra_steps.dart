import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../weekly_log/domain/area_counter_config.dart';
import 'checkin_cubit.dart';
import 'checkin_state.dart';
import 'checkin_steps.dart';

/// K1: a few weekly numbers per active area + "إيه اللي نفع؟". Every
/// field is optional; the step reads "تخطّي" until something is typed.
class CountersStep extends StatelessWidget {
  const CountersStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StepTitle(WeeklyLogStrings.countersTitle, note: WeeklyLogStrings.countersNote),
        for (final area in state.counterAreas) ...[
          DsCard(
            key: ValueKey('counters-${area.id}'),
            title: area.nameAr,
            areaId: area.id,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in AreaCounters.of(area.id))
                  NumberFieldRow(
                    key: ValueKey('${area.id}.${c.key}'),
                    label: c.label,
                    initial: state.extras.counter(area.id, c.key),
                    decimal: c.allowsDecimal,
                    onChanged: (t) => cubit.setCounter(area.id, c.key, t),
                  ),
                SizedBox(height: ds.space.x2),
                SyncedTextField(
                  value: state.extras.notes[area.id] ?? '',
                  hint: WeeklyLogStrings.whatWorkedHint,
                  label: WeeklyLogStrings.whatWorked,
                  minLines: 1,
                  maxLines: 2,
                  maxLength: 300,
                  onChanged: (t) => cubit.setCounterNote(area.id, t),
                ),
              ],
            ),
          ),
          SizedBox(height: ds.space.x3),
        ],
      ],
    );
  }
}

/// G3: once a month (first Friday). Weight, waist, energy 1–10; all
/// optional.
class BodyStep extends StatelessWidget {
  const BodyStep({super.key, required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    final x = state.extras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StepTitle(WeeklyLogStrings.bodyTitle, note: WeeklyLogStrings.bodyNote),
        DsCard(
          areaId: 'health',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NumberFieldRow(
                key: const ValueKey('body.weight'),
                label: WeeklyLogStrings.weight,
                initial: x.weightKg,
                decimal: true,
                onChanged: cubit.setWeight,
              ),
              NumberFieldRow(
                key: const ValueKey('body.waist'),
                label: WeeklyLogStrings.waist,
                initial: x.waistCm,
                decimal: true,
                onChanged: cubit.setWaist,
              ),
              SizedBox(height: ds.space.x3),
              Text(WeeklyLogStrings.energy, style: ds.type.label),
              SizedBox(height: ds.space.x2),
              Wrap(
                spacing: ds.space.x2,
                runSpacing: ds.space.x2,
                children: [
                  for (var v = 1; v <= 10; v++)
                    DsChip(
                      label: arNum(v),
                      selected: x.energy == v,
                      onSelected: (_) => cubit.toggleEnergy(v),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A label and a small numeric field on one line (the label wraps at
/// large text; the field keeps its width). Owns its text: the cubit only
/// gets the parsed value, so a half-typed "12." is not reformatted.
class NumberFieldRow extends StatefulWidget {
  const NumberFieldRow({
    super.key,
    required this.label,
    required this.onChanged,
    this.initial,
    this.decimal = false,
  });

  final String label;
  final num? initial;
  final bool decimal;
  final ValueChanged<String> onChanged;

  @override
  State<NumberFieldRow> createState() => _NumberFieldRowState();
}

class _NumberFieldRowState extends State<NumberFieldRow> {
  // Latin digits in the field (storage rule); the keyboard may still type
  // Arabic-Indic ones, which the cubit accepts.
  late final _controller = TextEditingController(text: widget.initial?.toString() ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x1),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(child: Text(widget.label, style: ds.type.body)),
          ),
          SizedBox(width: ds.space.x3),
          SizedBox(
            width: ds.space.x12 * 2,
            child: Semantics(
              label: widget.label,
              child: TextField(
                controller: _controller,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(7),
                  FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹.,٫]')),
                ],
                decoration: const InputDecoration(hintText: '–'),
                onChanged: widget.onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
