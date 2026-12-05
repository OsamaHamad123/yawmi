import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/month_money.dart';
import 'money_format.dart';

/// "وين راحت": one bar per category, biggest first. With a limit the bar is
/// spend / limit (and turns `warning` from 80%); without one it is relative
/// to the biggest category. Warning color is reserved for limits (UX §4.8).
class CategoryBudgets extends StatelessWidget {
  const CategoryBudgets({
    super.key,
    required this.items,
    required this.onEditLimits,
    this.eatingOutDays,
  });

  final List<CategoryBudget> items;
  final VoidCallback onEditLimits;

  /// G4: days with a food expense this month (null = don't show).
  final int? eatingOutDays;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      title: MoneyStrings.whereItWent,
      actionLabel: MoneyStrings.editLimits,
      onAction: onEditLimits,
      child: items.isEmpty
          ? Text(
              MoneyStrings.noExpenses,
              style: ds.type.body.copyWith(color: ds.colors.inkMuted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items) _Row(item: item),
                if (eatingOutDays != null)
                  Row(
                    children: [
                      DsIcon(
                        DsIcons.forkKnife,
                        size: 18,
                        color: ds.colors.inkMuted,
                      ),
                      SizedBox(width: ds.space.x2),
                      Expanded(
                        child: Text(
                          MoneyStrings.eatingOut(eatingOutDays!),
                          style: ds.type.caption.copyWith(
                            color: ds.colors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item});

  final CategoryBudget item;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final name = MoneyFormat.category(item.category);
    final limit = item.limit;
    final ratio = item.ratio;
    final level = item.level;
    final spentText = MoneyFormat.both(item.amounts);
    final barColor = level == BudgetLevel.ok ? c.primary : c.warning;
    final note = switch (level) {
      BudgetLevel.over => MoneyStrings.budgetOver(name),
      BudgetLevel.warn => MoneyStrings.budgetWarn(name, ((ratio ?? 0) * 100).round()),
      BudgetLevel.ok => null,
    };
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DsIcon(MoneyFormat.categoryIcon(item.category), size: 20, color: c.primary),
              SizedBox(width: ds.space.x2),
              Expanded(child: Text(name, style: ds.type.body)),
              if (level != BudgetLevel.ok) ...[
                DsIcon(DsIcons.warningCircle, size: 18, color: c.warning),
                SizedBox(width: ds.space.x1),
              ],
              Flexible(
                child: Text(
                  limit == null ? spentText : MoneyStrings.ofLimit(spentText, MoneyFormat.egp(limit)),
                  textAlign: TextAlign.end,
                  style: ds.type.numeric(ds.type.label),
                ),
              ),
            ],
          ),
          SizedBox(height: ds.space.x1),
          DsProgressBar(
            value: ratio ?? item.weight,
            color: barColor,
            semanticLabel: name,
            semanticValue: note ?? spentText,
          ),
          if (note != null)
            Text(note, style: ds.type.caption.copyWith(color: c.inkMuted)),
        ],
      ),
    );
  }
}
