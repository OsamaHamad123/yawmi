import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/expense.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/amount_parser.dart';
import '../widgets/balanced_rows.dart';
import '../widgets/today_format.dart';

/// What the sheet hands to the saver.
typedef ExpenseDraft = ({
  double amount,
  Currency currency,
  ExpenseCategory category,
  String? note,
});

/// Saves a draft; returns the stored row (null = rejected).
typedef ExpenseSaver = Future<Expense?> Function(ExpenseDraft draft);

/// The 3-second expense sheet (UX §4.3.1): keypad → category = saved and
/// closed. Returns the last saved expense (for the undo toast), or null.
Future<Expense?> showExpenseSheet(BuildContext context, {required ExpenseSaver onSave}) =>
    showDsSheet<Expense>(
      context: context,
      builder: (_) => ExpenseSheet(onSave: onSave),
    );

class ExpenseSheet extends StatefulWidget {
  const ExpenseSheet({super.key, required this.onSave});

  final ExpenseSaver onSave;

  @override
  State<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<ExpenseSheet> {
  String _amount = '';
  Currency _currency = Currency.egp;
  bool _noteOpen = false;
  bool _needAmount = false;
  bool _savedOne = false;
  bool _saving = false;
  final _note = TextEditingController();

  double? get _parsed => parseAmount(_amount);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _unit => _currency == Currency.egp ? TodayStrings.currencyEgp : TodayStrings.currencyUsd;

  /// [keepOpen] = long-press: save and start the next one ("ضيف كمان").
  Future<void> _save(ExpenseCategory category, {bool keepOpen = false}) async {
    final amount = _parsed;
    if (amount == null) return _askAmount();
    if (_saving) return;
    _saving = true;
    final saved = await widget.onSave((
      amount: amount,
      currency: _currency,
      category: category,
      note: _note.text,
    ));
    _saving = false;
    if (!mounted || saved == null) return;
    DsHaptics.log();
    if (keepOpen) {
      setState(() {
        _amount = '';
        _note.clear();
        _savedOne = true;
        _needAmount = false;
      });
      return;
    }
    Navigator.of(context).pop(saved);
  }

  void _askAmount() => setState(() => _needAmount = true);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final valid = _parsed != null;
    final hint = _needAmount && !valid
        ? TodayStrings.invalidAmount
        : (_savedOne ? TodayStrings.addMore : TodayStrings.pickCategoryHint);

    // Expenses saved in "ضيف كمان" mode are already in the list below the
    // sheet; only the one that closes it gets the undo toast.
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsSectionTitle(
            TodayStrings.expenseTitle,
            trailing: _CurrencyToggle(
              currency: _currency,
              onChanged: (c) => setState(() => _currency = c),
            ),
          ),
          SizedBox(height: ds.space.x2),
          DsAmountDisplay(value: _amount, unit: _unit),
          SizedBox(height: ds.space.x1),
          Semantics(
            liveRegion: true,
            child: Text(
              hint,
              key: const ValueKey('expense-hint'),
              textAlign: TextAlign.center,
              style: ds.type.caption.copyWith(
                color: _needAmount && !valid ? ds.colors.warning : ds.colors.inkMuted,
              ),
            ),
          ),
          if (_noteOpen) ...[
            SizedBox(height: ds.space.x2),
            TextField(
              controller: _note,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(hintText: TodayStrings.noteHint),
            ),
          ],
          SizedBox(height: ds.space.x3),
          // Categories ABOVE the keypad: after the last digit the thumb moves
          // a short way up to save (UX §4.3.1).
          BalancedRows(
            columns: scale > 1.3 ? 2 : 3,
            gap: ds.space.x2,
            children: [
              for (final c in ExpenseCategory.values)
                GestureDetector(
                  key: ValueKey('category-${c.name}'),
                  onLongPress: valid ? () => _save(c, keepOpen: true) : null,
                  child: DsChip(
                    label: TodayFormat.category(c),
                    icon: TodayFormat.categoryIcon(c),
                    large: true,
                    enabled: valid,
                    haptic: DsHaptic.none,
                    onSelected: (_) => _save(c),
                    onDisabledTap: _askAmount,
                  ),
                ),
            ],
          ),
          SizedBox(height: ds.space.x3),
          DsNumericKeypad(
            value: _amount,
            onChanged: (v) => setState(() {
              _amount = v;
              _needAmount = false;
            }),
          ),
          if (!_noteOpen)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: DsButton(
                label: TodayStrings.addNote,
                icon: DsIcons.notePencil,
                variant: DsButtonVariant.ghost,
                size: DsButtonSize.small,
                onPressed: () => setState(() => _noteOpen = true),
              ),
            ),
        ],
    );
  }
}

/// "ج.م ⇄ $": a small two-choice toggle in the title row.
class _CurrencyToggle extends StatelessWidget {
  const _CurrencyToggle({required this.currency, required this.onChanged});

  final Currency currency;
  final ValueChanged<Currency> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      label: TodayStrings.switchCurrency,
      container: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DsChip(
            key: const ValueKey('currency-egp'),
            label: TodayStrings.currencyEgp,
            semanticLabel: TodayStrings.currencyEgpName,
            selected: currency == Currency.egp,
            onSelected: (_) => onChanged(Currency.egp),
          ),
          SizedBox(width: ds.space.x1),
          DsChip(
            key: const ValueKey('currency-usd'),
            label: TodayStrings.currencyUsd,
            semanticLabel: TodayStrings.currencyUsdName,
            selected: currency == Currency.usd,
            onSelected: (_) => onChanged(Currency.usd),
          ),
        ],
      ),
    );
  }
}
