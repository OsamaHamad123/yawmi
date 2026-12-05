import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/recurring_expense.dart';
import 'money_format.dart';

/// J7 "اشتراك مستحق": one row per due subscription, with one-tap
/// "سجّله" and "مش هالشهر". Shown at the top of Money only when something
/// is due; nothing is ever logged without this tap.
class DueSubscriptionsCard extends StatelessWidget {
  const DueSubscriptionsCard({
    super.key,
    required this.due,
    required this.onConfirm,
    required this.onSkip,
  });

  final List<RecurringExpense> due;
  final ValueChanged<RecurringExpense> onConfirm;
  final ValueChanged<RecurringExpense> onSkip;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      title: MoneyStrings.dueTitle,
      color: ds.colors.primarySoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in due)
            Padding(
              key: ValueKey('due-${r.id}'),
              padding: EdgeInsets.only(bottom: ds.space.x2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      DsIcon(
                        MoneyFormat.categoryIcon(r.category),
                        size: 22,
                        color: ds.colors.primary,
                      ),
                      SizedBox(width: ds.space.x2),
                      Expanded(child: Text(r.name, style: ds.type.bodyL)),
                      Text(
                        MoneyFormat.amount(r.amount, r.currency),
                        style: ds.type.numeric(ds.type.label),
                      ),
                    ],
                  ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: ds.space.x2,
                    children: [
                      DsButton(
                        label: MoneyStrings.skipDue,
                        variant: DsButtonVariant.ghost,
                        size: DsButtonSize.small,
                        onPressed: () => onSkip(r),
                      ),
                      DsButton(
                        key: ValueKey('confirm-${r.id}'),
                        label: MoneyStrings.confirmDue,
                        icon: DsIcons.check,
                        size: DsButtonSize.small,
                        haptic: DsHaptic.log,
                        onPressed: () => onConfirm(r),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// All fixed monthly expenses: tap = edit, swipe = delete.
class SubscriptionsCard extends StatelessWidget {
  const SubscriptionsCard({
    super.key,
    required this.items,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<RecurringExpense> items;
  final VoidCallback onAdd;
  final ValueChanged<RecurringExpense> onEdit;
  final ValueChanged<RecurringExpense> onDelete;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4),
            child: DsSectionTitle(
              MoneyStrings.subsTitle,
              trailing: DsButton(
                key: const ValueKey('recurring-add'),
                label: MoneyStrings.add,
                icon: DsIcons.plus,
                variant: DsButtonVariant.ghost,
                size: DsButtonSize.small,
                onPressed: onAdd,
              ),
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: ds.space.x4,
                vertical: ds.space.x2,
              ),
              child: Text(
                MoneyStrings.noSubs,
                style: ds.type.body.copyWith(color: ds.colors.inkMuted),
              ),
            )
          else
            for (final r in items)
              DsListRow(
                key: ValueKey('recurring-${r.id}'),
                deleteKey: ValueKey('del-recurring-${r.id}'),
                leadingIcon: MoneyFormat.categoryIcon(r.category),
                title: r.name,
                subtitle: [
                  MoneyStrings.everyMonthOn(r.dayOfMonth),
                  if (r.isWork) MoneyStrings.workTag,
                ].join(' · '),
                trailingText: MoneyFormat.amount(r.amount, r.currency),
                onTap: () => onEdit(r),
                onDelete: () => onDelete(r),
              ),
        ],
      ),
    );
  }
}
