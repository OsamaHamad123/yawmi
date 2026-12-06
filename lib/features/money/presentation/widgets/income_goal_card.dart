import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/storage/local_store.dart';
import '../../domain/income_goal.dart';
import '../../domain/money_repository.dart';
import 'limits_sheet.dart' show parseLimit;

/// "دخل هالشهر: $X من $Y" on the Week screen: the plan's first priority
/// (income) next to the week's work, instead of hidden in Money. Without a
/// target it asks for one. Re-reads the cache when money changes.
class IncomeGoalCard extends StatefulWidget {
  const IncomeGoalCard({
    super.key,
    required this.money,
    required this.store,
    this.today = DateTime.now,
  });

  final MoneyRepository money;
  final LocalStore store;
  final DateTime Function() today;

  @override
  State<IncomeGoalCard> createState() => _IncomeGoalCardState();
}

class _IncomeGoalCardState extends State<IncomeGoalCard> {
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.money.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Future<void> _editGoal() async {
    final goal = await showDsSheet<int>(
      context: context,
      title: MoneyStrings.incomeGoalTitle,
      builder: (_) => _GoalForm(current: IncomeGoal.read(widget.store)),
    );
    if (goal == null) return;
    await IncomeGoal.write(widget.store, goal);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final t = widget.today();
    final income = widget.money.cachedIncome(DateTime(t.year, t.month), t);
    final earned = IncomeGoal.earnedUsd(income, widget.money.usdEgpRate).round();
    final goal = IncomeGoal.read(widget.store);
    if (goal == null) {
      return DsCard(
        padding: EdgeInsets.zero,
        child: DsListRow(
          key: const ValueKey('income-goal-empty'),
          leadingIcon: DsIcons.briefcase,
          title: MoneyStrings.incomeGoalSet,
          subtitle: MoneyStrings.incomeGoalWhy,
          trailing: ExcludeSemantics(child: DsIcon(DsIconsBold.plus, size: 20, color: c.primary)),
          onTap: _editGoal,
        ),
      );
    }
    final value = MoneyStrings.incomeGoalOf(earned, goal);
    return DsCard(
      key: const ValueKey('income-goal'),
      title: MoneyStrings.incomeGoalCardTitle,
      trailing: DsIconButton(
        icon: DsIcons.pencilSimple,
        semanticLabel: MoneyStrings.incomeGoalTitle,
        onPressed: _editGoal,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(value, style: ds.type.numeric(ds.type.title)),
          SizedBox(height: ds.space.x2),
          DsProgressBar(
            value: (earned / goal).clamp(0, 1).toDouble(),
            semanticLabel: MoneyStrings.incomeGoalCardTitle,
            semanticValue: value,
          ),
          if (widget.money.usdEgpRate == null && income.any((i) => i.currency.name != 'usd')) ...[
            SizedBox(height: ds.space.x2),
            Text(MoneyStrings.incomeGoalNoRate, style: ds.type.caption.copyWith(color: c.inkMuted)),
          ],
        ],
      ),
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({required this.current});

  final int? current;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late final _field = TextEditingController(text: widget.current?.toString() ?? '');

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('income-goal-field'),
          controller: _field,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]'))],
          decoration: const InputDecoration(
            prefixText: r'$ ',
            hintText: MoneyStrings.incomeGoalHint,
          ),
        ),
        SizedBox(height: ds.space.x4),
        DsButton(
          key: const ValueKey('income-goal-save'),
          label: MoneyStrings.save,
          expand: true,
          onPressed: () => Navigator.of(context).pop(parseLimit(_field.text)?.round() ?? 0),
        ),
      ],
    );
  }
}
