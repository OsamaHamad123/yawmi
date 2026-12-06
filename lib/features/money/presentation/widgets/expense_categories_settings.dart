import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/expense_habits.dart';
import '../expense_categories_cubit.dart';
import 'money_format.dart';

/// Settings row "أنواع المصاريف" (mounted by the settings page, money group):
/// opens a sheet to rename or hide expense categories on this device.
/// Nothing at all when the money feature isn't registered (tests).
class ExpenseCategoriesSettingsRow extends StatefulWidget {
  const ExpenseCategoriesSettingsRow({super.key, this.cubit});

  /// Injectable for tests; defaults to a new `sl<ExpenseCategoriesCubit>()`.
  final ExpenseCategoriesCubit? cubit;

  @override
  State<ExpenseCategoriesSettingsRow> createState() => _ExpenseCategoriesSettingsRowState();
}

class _ExpenseCategoriesSettingsRowState extends State<ExpenseCategoriesSettingsRow> {
  ExpenseCategoriesCubit? _cubit;
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit;
    if (_cubit == null && sl.isRegistered<ExpenseCategoriesCubit>()) {
      _cubit = sl<ExpenseCategoriesCubit>();
      _owns = true;
    }
  }

  @override
  void dispose() {
    if (_owns) _cubit?.close();
    super.dispose();
  }

  Future<void> _open(ExpenseCategoriesCubit cubit) => showDsSheet<void>(
    context: context,
    title: MoneyStrings.categoriesSettings,
    builder: (_) => BlocProvider.value(value: cubit, child: const _CategoriesSheet()),
  );

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<ExpenseCategoriesCubit, CategoryPrefs>(
      bloc: cubit,
      builder: (context, prefs) => DsListRow(
        key: const ValueKey('expense-categories-settings'),
        title: MoneyStrings.categoriesSettings,
        subtitle: MoneyStrings.categoriesHint,
        leadingIcon: DsIcons.receipt,
        trailingText: MoneyStrings.categoriesSummary(
          ExpenseCategory.values.where(prefs.isHidden).length,
        ),
        onTap: () => _open(cubit),
      ),
    );
  }
}

class _CategoriesSheet extends StatelessWidget {
  const _CategoriesSheet();

  Future<void> _rename(BuildContext context, ExpenseCategory c) async {
    final cubit = context.read<ExpenseCategoriesCubit>();
    final label = await showDsSheet<String>(
      context: context,
      title: MoneyStrings.renameCategory,
      builder: (_) => _RenameSheet(initial: cubit.state.labelOf(c) ?? '', fallback: c),
    );
    if (label != null) await cubit.rename(c, label);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocBuilder<ExpenseCategoriesCubit, CategoryPrefs>(
      builder: (context, prefs) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            MoneyStrings.categoriesHint,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x2),
          for (final c in ExpenseCategory.values)
            DsListRow(
              key: ValueKey('category-row-${c.name}'),
              title: prefs.labelOf(c) ?? MoneyFormat.defaultCategory(c),
              // Renamed: show what it was, so the id stays recognisable.
              subtitle: prefs.labelOf(c) == null ? null : MoneyFormat.defaultCategory(c),
              leadingIcon: MoneyFormat.categoryIcon(c),
              onTap: () => _rename(context, c),
              trailing: c == CategoryPrefs.alwaysVisible
                  ? Text(
                      MoneyStrings.otherAlwaysShown,
                      style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
                    )
                  : DsChip(
                      key: ValueKey('category-visible-${c.name}'),
                      label: MoneyStrings.showInSheet,
                      icon: DsIcons.check,
                      selected: !prefs.isHidden(c),
                      semanticLabel:
                          '${MoneyStrings.showInSheet}: '
                          '${prefs.labelOf(c) ?? MoneyFormat.defaultCategory(c)}',
                      onSelected: (on) =>
                          context.read<ExpenseCategoriesCubit>().setVisible(c, visible: on),
                    ),
            ),
        ],
      ),
    );
  }
}

/// One text field + save; pops with the new label ('' = default name).
class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.initial, required this.fallback});

  final String initial;
  final ExpenseCategory fallback;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_text.text);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('category-name-field'),
          controller: _text,
          autofocus: true,
          maxLength: CategoryPrefs.maxLabelLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: MoneyFormat.defaultCategory(widget.fallback),
            helperText: MoneyStrings.renameHint,
          ),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(label: MoneyStrings.saveName, expand: true, onPressed: _save),
      ],
    );
  }
}
