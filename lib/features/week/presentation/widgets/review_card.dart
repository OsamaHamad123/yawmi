import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/weekly_review.dart';

/// Claude's Friday review (summary, wins, next focus).
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final WeeklyReview review;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: WeekStrings.reviewTitle,
    trailing: Icon(Icons.auto_awesome_rounded, color: Theme.of(context).colorScheme.secondary),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Part(label: WeekStrings.reviewSummary, text: review.summary),
        _Part(label: WeekStrings.reviewWins, text: review.wins),
        _Part(label: WeekStrings.reviewNextFocus, text: review.nextFocus),
      ],
    ),
  );
}

class _Part extends StatelessWidget {
  const _Part({required this.label, required this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.trim().isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 2),
          Text(text!, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
        ],
      ),
    );
  }
}
