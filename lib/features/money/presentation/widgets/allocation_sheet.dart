import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/income.dart';
import '../../domain/allocation.dart';
import 'money_format.dart';

/// What the user chose in the split sheet.
sealed class AllocationChoice {
  const AllocationChoice();
}

/// "سجّل التقسيم".
final class AllocationConfirmed extends AllocationChoice {
  const AllocationConfirmed(this.parts);
  final Map<Envelope, double> parts;
}

/// "شيل التقسيم" (only offered when the income was split before).
final class AllocationCleared extends AllocationChoice {
  const AllocationCleared();
}

/// J4: after an income is saved (or when an income row is tapped), suggest
/// splitting it by the configured percentages. Null = "مش هلأ" / dismissed.
Future<AllocationChoice?> showAllocationSheet(
  BuildContext context, {
  required Income income,
  required AllocationSettings settings,
}) => showDsSheet<AllocationChoice>(
  context: context,
  title: MoneyStrings.allocationSheetTitle,
  builder: (_) => AllocationForm(income: income, settings: settings),
);

class AllocationForm extends StatelessWidget {
  const AllocationForm({
    super.key,
    required this.income,
    required this.settings,
  });

  final Income income;
  final AllocationSettings settings;

  static String label(Envelope e) => switch (e) {
    Envelope.savings => MoneyStrings.envSavings,
    Envelope.debt => MoneyStrings.envDebt,
    Envelope.work => MoneyStrings.envWork,
    Envelope.vault => MoneyStrings.envVault,
  };

  static IconData icon(Envelope e) => switch (e) {
    Envelope.savings => DsIcons.piggyBank,
    Envelope.debt => DsIcons.receipt,
    Envelope.work => DsIcons.briefcase,
    Envelope.vault => DsIcons.wallet,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final parts = AllocationMath.split(income.amount, settings);
    final wasSplit = income.allocation != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          MoneyFormat.amount(income.amount, income.currency),
          textAlign: TextAlign.center,
          style: ds.type.numeric(ds.type.display),
        ),
        SizedBox(height: ds.space.x2),
        for (final e in Envelope.values)
          if (parts[e] != null)
            DsListRow(
              key: ValueKey('alloc-${e.name}'),
              leadingIcon: icon(e),
              title: label(e),
              subtitle: MoneyStrings.percent(settings.percentOf(e)),
              trailingText: MoneyFormat.amount(parts[e]!, income.currency),
            ),
        SizedBox(height: ds.space.x2),
        Text(
          MoneyStrings.allocationHint,
          style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x3),
        DsButton(
          label: MoneyStrings.allocationConfirm,
          size: DsButtonSize.large,
          expand: true,
          haptic: DsHaptic.log,
          onPressed: () =>
              Navigator.of(context).pop(AllocationConfirmed(parts)),
        ),
        SizedBox(height: ds.space.x2),
        DsButton(
          label: wasSplit
              ? MoneyStrings.allocationClear
              : MoneyStrings.allocationSkip,
          variant: DsButtonVariant.ghost,
          expand: true,
          onPressed: () =>
              Navigator.of(context)
                  .pop(wasSplit ? const AllocationCleared() : null),
        ),
      ],
    );
  }
}
