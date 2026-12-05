import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/amount_parser.dart';
import 'expense_list.dart';
import 'today_format.dart';

typedef AddExpense = Future<bool> Function({
  required double amount,
  required Currency currency,
  required ExpenseCategory category,
  String? note,
});

/// Type an amount, tap a category chip → saved. Two taps total.
class QuickExpenseCard extends StatefulWidget {
  const QuickExpenseCard({
    super.key,
    required this.expenses,
    required this.totals,
    required this.onAdd,
    required this.onDelete,
    required this.onRestore,
  });

  final List<Expense> expenses;
  final Map<Currency, double> totals;
  final AddExpense onAdd;
  final Future<Expense?> Function(String id) onDelete;
  final ValueChanged<Expense> onRestore;

  @override
  State<QuickExpenseCard> createState() => _QuickExpenseCardState();
}

class _QuickExpenseCardState extends State<QuickExpenseCard> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  Currency _currency = Currency.egp;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(ExpenseCategory category) async {
    final messenger = ScaffoldMessenger.of(context);
    final amount = parseAmount(_amount.text);
    if (amount == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(TodayStrings.invalidAmount)));
      return;
    }
    // Clear right away so a second expense can be typed immediately.
    final note = _note.text;
    _amount.clear();
    _note.clear();
    await widget.onAdd(amount: amount, currency: _currency, category: category, note: note);
  }

  Future<void> _delete(Expense e) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await widget.onDelete(e.id);
    if (removed == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(TodayStrings.expenseDeleted),
          action: SnackBarAction(label: S.undo, onPressed: () => widget.onRestore(removed)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: TodayStrings.expenseTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: TodayStrings.amountHint,
                    hintStyle: theme.textTheme.titleLarge
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<Currency>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: Currency.egp, label: Text(S.egp)),
                  ButtonSegment(value: Currency.usd, label: Text(S.usd)),
                ],
                selected: {_currency},
                onSelectionChanged: (s) => setState(() => _currency = s.first),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              isDense: true,
              hintText: TodayStrings.noteHint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            TodayStrings.pickCategoryHint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in ExpenseCategory.values)
                ActionChip(
                  label: Text(TodayFormat.category(c)),
                  onPressed: () => _save(c),
                ),
            ],
          ),
          const Divider(height: 24),
          ExpenseList(expenses: widget.expenses, totals: widget.totals, onDelete: _delete),
        ],
      ),
    );
  }
}
