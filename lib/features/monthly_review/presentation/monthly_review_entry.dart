import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/utils/dates.dart';
import '../domain/monthly_review.dart';
import '../domain/monthly_review_repository.dart';
import '../domain/monthly_review_schedule.dart';
import 'monthly_review_page.dart';

/// The way into the monthly review: one row in Week's "المراجعات" section
/// (its only home). From the month's last Friday until the review is saved
/// the row's subtitle says it is due. With [promptOnly], a prompt card in
/// that window and nothing otherwise. Renders nothing when the feature is
/// not registered (tests of the host screens).
class MonthlyReviewEntry extends StatefulWidget {
  const MonthlyReviewEntry({super.key, this.promptOnly = false, this.repository, this.today});

  final bool promptOnly;

  /// Injectable for widget tests; defaults to `sl`.
  final MonthlyReviewRepository? repository;
  final DateTime Function()? today;

  @override
  State<MonthlyReviewEntry> createState() => _MonthlyReviewEntryState();
}

class _MonthlyReviewEntryState extends State<MonthlyReviewEntry> {
  MonthlyReviewRepository? _repo;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _repo =
        widget.repository ??
        (sl.isRegistered<MonthlyReviewRepository>() ? sl<MonthlyReviewRepository>() : null);
    _sub = _repo?.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    if (repo == null) return const SizedBox.shrink();
    final ds = context.ds;
    final today = (widget.today ?? Dates.today)();
    final current = MonthlyReview.monthOf(today);
    final doneThisMonth = repo.cached().any((r) => r.month == current && !r.isEmpty);
    void open() => MonthlyReviewPage.open(context);

    if (widget.promptOnly) {
      if (!MonthlyReviewSchedule.isInWindow(today) || doneThisMonth) {
        return const SizedBox.shrink();
      }
      // Carries its own top gap, so the host adds none when it's hidden.
      return Padding(
        padding: EdgeInsetsDirectional.only(top: ds.space.x4),
        child: DsCard(
          key: const ValueKey('monthly-review-due'),
          title: MonthlyReviewStrings.dueTitle(current),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(MonthlyReviewStrings.dueBody, style: ds.type.body),
              SizedBox(height: ds.space.x3),
              DsButton(label: MonthlyReviewStrings.start, icon: DsIcons.calendar, onPressed: open),
            ],
          ),
        ),
      );
    }
    return DsListRow(
      key: const ValueKey('monthly-review-row'),
      title: MonthlyReviewStrings.entry,
      subtitle: doneThisMonth
          ? MonthlyReviewStrings.entryDone(current)
          : MonthlyReviewSchedule.isInWindow(today)
          ? MonthlyReviewStrings.dueTitle(current)
          : MonthlyReviewStrings.entryHint,
      leadingIcon: DsIcons.calendar,
      trailing: DsIcon(DsIcons.caretRight, color: ds.colors.inkMuted),
      onTap: open,
    );
  }
}
