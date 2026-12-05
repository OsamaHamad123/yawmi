import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../money/presentation/widgets/money_format.dart';
import '../../week/presentation/checkin/checkin_steps.dart' show SyncedTextField;
import '../domain/month_numbers.dart';
import '../domain/monthly_review.dart';
import 'monthly_review_archive_page.dart';
import 'monthly_review_cubit.dart';
import 'monthly_review_state.dart';

/// I4: rate each active area 1–10, «أهم حاجة نجحت», «تعديل واحد», above
/// the month's numbers (computed, read-only). Full screen on the root
/// navigator, like the check-in.
class MonthlyReviewPage extends StatelessWidget {
  const MonthlyReviewPage({super.key, this.month, this.cubit});

  /// Any day of the month to open; null = the schedule's default.
  final DateTime? month;

  /// Injectable for widget tests.
  final MonthlyReviewCubit? cubit;

  static Future<void> open(BuildContext context, {DateTime? month}) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => MonthlyReviewPage(month: month)));

  @override
  Widget build(BuildContext context) => BlocProvider<MonthlyReviewCubit>(
    create: (_) => (cubit ?? sl<MonthlyReviewCubit>())..load(month: month),
    child: const _MonthlyReviewView(),
  );
}

class _MonthlyReviewView extends StatelessWidget {
  const _MonthlyReviewView();

  @override
  Widget build(BuildContext context) => BlocConsumer<MonthlyReviewCubit, MonthlyReviewState>(
    listenWhen: (a, b) =>
        a.status != MonthlyReviewStatus.saved && b.status == MonthlyReviewStatus.saved,
    listener: (context, state) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(const SnackBar(content: Text(MonthlyReviewStrings.saved)));
      Navigator.of(context).maybePop();
    },
    builder: (context, state) {
      final month = state.month;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            month == null ? MonthlyReviewStrings.entry : MonthlyReviewStrings.title(month),
          ),
          actions: [
            DsIconButton(
              icon: DsIcons.list,
              semanticLabel: MonthlyReviewStrings.archive,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider.value(
                    value: context.read<MonthlyReviewCubit>(),
                    child: const MonthlyReviewArchivePage(),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: state.draft == null ? const DsLoading() : _Form(state: state),
      );
    },
  );
}

class _Form extends StatelessWidget {
  const _Form({required this.state});

  final MonthlyReviewState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<MonthlyReviewCubit>();
    final draft = state.draft!;
    final gap = SizedBox(height: ds.space.x4);
    return ListView(
      padding: EdgeInsetsDirectional.all(ds.space.screen),
      children: [
        if (state.choices.length > 1) ...[
          Semantics(
            label: MonthlyReviewStrings.monthPicker,
            container: true,
            child: Wrap(
              spacing: ds.space.x2,
              children: [
                for (final m in state.choices)
                  DsChip(
                    key: ValueKey('month-${m.year}-${m.month}'),
                    label: MonthlyReviewStrings.monthYear(m),
                    selected: m == state.month,
                    onSelected: (_) => cubit.selectMonth(m),
                  ),
              ],
            ),
          ),
          gap,
        ],
        if (state.numbers case final n?) MonthNumbersCard(numbers: n),
        gap,
        const DsSectionTitle(MonthlyReviewStrings.ratingsTitle),
        SizedBox(height: ds.space.x1),
        Text(
          MonthlyReviewStrings.ratingsNote,
          style: ds.type.body.copyWith(color: ds.colors.inkMuted),
        ),
        SizedBox(height: ds.space.x3),
        for (final area in state.areas) ...[
          DsCard(
            key: ValueKey('rate-${area.id}'),
            title: area.nameAr,
            areaId: area.id,
            child: Wrap(
              spacing: ds.space.x2,
              runSpacing: ds.space.x2,
              children: [
                for (var v = MonthlyReview.minRating; v <= MonthlyReview.maxRating; v++)
                  DsChip(
                    label: arNum(v),
                    areaId: area.id,
                    semanticLabel: MonthlyReviewStrings.ratingLabel(area.nameAr, v),
                    selected: draft.ratings[area.id] == v,
                    onSelected: (_) => cubit.setRating(area.id, v),
                  ),
              ],
            ),
          ),
          SizedBox(height: ds.space.x3),
        ],
        gap,
        Text(MonthlyReviewStrings.best, style: ds.type.label),
        SizedBox(height: ds.space.x2),
        SyncedTextField(
          key: ValueKey('best-${state.month}'),
          value: draft.best ?? '',
          hint: MonthlyReviewStrings.bestHint,
          label: MonthlyReviewStrings.best,
          minLines: 2,
          maxLines: 4,
          maxLength: MonthlyReview.maxText,
          onChanged: cubit.setBest,
        ),
        gap,
        Text(MonthlyReviewStrings.oneChange, style: ds.type.label),
        SizedBox(height: ds.space.x2),
        SyncedTextField(
          key: ValueKey('change-${state.month}'),
          value: draft.oneChange ?? '',
          hint: MonthlyReviewStrings.oneChangeHint,
          label: MonthlyReviewStrings.oneChange,
          minLines: 2,
          maxLines: 4,
          maxLength: MonthlyReview.maxText,
          onChanged: cubit.setOneChange,
        ),
        SizedBox(height: ds.space.x6),
        DsButton(
          label: state.wasSaved ? MonthlyReviewStrings.update : MonthlyReviewStrings.save,
          icon: DsIcons.check,
          expand: true,
          loading: state.status == MonthlyReviewStatus.saving,
          onPressed: state.canSave ? cubit.save : null,
        ),
        SizedBox(height: ds.space.x6),
      ],
    );
  }
}

/// The month's numbers, computed from the logs (read-only).
class MonthNumbersCard extends StatelessWidget {
  const MonthNumbersCard({super.key, required this.numbers});

  final MonthNumbers numbers;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final n = numbers;
    if (n.isEmpty) {
      return const DsCard(
        title: MonthlyReviewStrings.numbers,
        child: DsEmptyState(
          compact: true,
          icon: DsIconsDuotone.chartBar,
          message: MonthlyReviewStrings.numbersEmpty,
        ),
      );
    }
    final spend = n.spendEgp != null ? MoneyFormat.egp(n.spendEgp!) : MoneyFormat.both(n.spend);
    final rows = [
      (
        DsIcons.mosque,
        MonthlyReviewStrings.rowPrayers,
        MonthlyReviewStrings.prayers(n.prayersOnTime, n.prayersPossible),
      ),
      (
        DsIcons.sunHorizon,
        MonthlyReviewStrings.rowFajr,
        MonthlyReviewStrings.fajr(n.fajrDays, n.daysCounted),
      ),
      (
        DsIcons.bookOpen,
        MonthlyReviewStrings.rowQuran,
        MonthlyReviewStrings.quran(n.quranPages, n.quranDays),
      ),
      (
        DsIcons.barbell,
        MonthlyReviewStrings.rowGym,
        MonthlyReviewStrings.gym(n.gymDays, n.gymTarget),
      ),
      (
        DsIcons.bed,
        MonthlyReviewStrings.rowSleep,
        MonthlyReviewStrings.sleep(n.sleepOnTarget, n.sleepNights),
      ),
      (
        DsIcons.receipt,
        MonthlyReviewStrings.rowMoneyDays,
        MonthlyReviewStrings.moneyDays(n.moneyDays, n.daysCounted),
      ),
      (DsIcons.wallet, MonthlyReviewStrings.rowSpend, spend),
      (DsIcons.star, MonthlyReviewStrings.rowWins, MonthlyReviewStrings.wins(n.wins)),
    ];
    return DsCard(
      title: MonthlyReviewStrings.numbers,
      padding: EdgeInsetsDirectional.only(top: ds.space.x4, bottom: ds.space.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.x4),
            child: Text(
              MonthlyReviewStrings.daysCounted(n.daysCounted),
              style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
            ),
          ),
          for (final (icon, label, value) in rows)
            DsListRow(title: label, leadingIcon: icon, subtitle: value),
        ],
      ),
    );
  }
}
