import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../domain/weekly_review.dart';

/// The week's review: Claude's (✦) or Osama's own check-in.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final WeeklyReview review;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final mine = review.writtenBy == 'user';
    return DsCard(
      title: mine ? WeekStrings.myReviewTitle : WeekStrings.reviewTitle,
      trailing: DsIcon(mine ? DsIcons.notePencil : DsIcons.sparkle, color: ds.colors.primary),
      child: ReviewBody(review: review),
    );
  }
}

/// Summary / wins / next focus, each only when present.
class ReviewBody extends StatelessWidget {
  const ReviewBody({super.key, required this.review});

  final WeeklyReview review;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Part(label: WeekStrings.reviewSummary, text: review.summary),
      _Part(label: WeekStrings.reviewWins, text: review.wins),
      _Part(label: WeekStrings.reviewNextFocus, text: review.nextFocus),
    ],
  );
}

class _Part extends StatelessWidget {
  const _Part({required this.label, required this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.trim().isEmpty) return const SizedBox.shrink();
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: ds.space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ds.type.label.copyWith(color: ds.colors.primary)),
          SizedBox(height: ds.space.x1),
          Text(text!, style: ds.type.body.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
