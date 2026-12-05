import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/utils/dates.dart';
import '../../domain/money_calculator.dart';
import '../../domain/receivable.dart';
import 'money_format.dart';

/// J5: open receivables. Tap = edit, "وصلت" = mark paid, swipe = delete
/// (the page shows the undo toasts).
class ReceivablesCard extends StatelessWidget {
  const ReceivablesCard({
    super.key,
    required this.items,
    required this.today,
    required this.onAdd,
    required this.onEdit,
    required this.onPaid,
    required this.onDelete,
  });

  final List<Receivable> items;
  final DateTime today;
  final VoidCallback onAdd;
  final ValueChanged<Receivable> onEdit;
  final ValueChanged<Receivable> onPaid;
  final ValueChanged<Receivable> onDelete;

  String _subtitle(Receivable r) {
    final expected = r.expectedOn;
    return [
      if (expected != null)
        r.isOverdue(today)
            ? MoneyStrings.overdueLabel(Dates.daysBetween(expected, today))
            : MoneyStrings.expectedLabel(MoneyFormat.shortDate(expected)),
      if (r.lastFollowUpOn != null)
        MoneyStrings.followUpLabel(MoneyFormat.shortDate(r.lastFollowUpOn!)),
      ?r.note,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    var total = const CurrencyAmounts();
    for (final r in items) {
      total = total.add(r.amount, r.currency);
    }
    return DsCard(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4),
            child: DsSectionTitle(
              MoneyStrings.receivablesTitle,
              trailing: DsButton(
                key: const ValueKey('receivable-add'),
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
                MoneyStrings.noReceivables,
                style: ds.type.body.copyWith(color: c.inkMuted),
              ),
            )
          else ...[
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4),
              child: Text(
                MoneyStrings.receivablesTotal(MoneyFormat.both(total)),
                style: ds.type.caption.copyWith(color: c.inkMuted),
              ),
            ),
            for (final r in items)
              DsListRow(
                key: ValueKey('receivable-${r.id}'),
                deleteKey: ValueKey('del-receivable-${r.id}'),
                leadingIcon: r.isOverdue(today)
                    ? DsIcons.warningCircle
                    : DsIcons.handHeart,
                leadingColor: r.isOverdue(today) ? c.warning : c.success,
                title:
                    '${r.fromWhom} · ${MoneyFormat.amount(r.amount, r.currency)}',
                subtitle: _subtitle(r),
                onTap: () => onEdit(r),
                onDelete: () => onDelete(r),
                trailing: DsButton(
                  key: ValueKey('paid-${r.id}'),
                  label: MoneyStrings.markPaid,
                  icon: DsIcons.check,
                  variant: DsButtonVariant.secondary,
                  size: DsButtonSize.small,
                  onPressed: () => onPaid(r),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
