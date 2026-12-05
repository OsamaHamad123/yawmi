import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../domain/monthly_review.dart';
import 'monthly_review_cubit.dart';
import 'monthly_review_state.dart';

/// Past monthly reviews, newest first. Tapping one opens it in the form
/// (shares the form's cubit, so it switches month in place).
class MonthlyReviewArchivePage extends StatelessWidget {
  const MonthlyReviewArchivePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(MonthlyReviewStrings.archive)),
    body: BlocBuilder<MonthlyReviewCubit, MonthlyReviewState>(
      buildWhen: (a, b) => a.archive != b.archive || a.allAreas != b.allAreas,
      builder: (context, state) {
        if (state.archive.isEmpty) {
          return const DsEmptyState(
            icon: DsIconsDuotone.calendar,
            message: MonthlyReviewStrings.noArchive,
          );
        }
        final ds = context.ds;
        return ListView(
          padding: EdgeInsetsDirectional.all(ds.space.screen),
          children: [
            for (final r in state.archive) ...[
              DsCard(
                key: ValueKey('archive-${r.cacheKey}'),
                title: MonthlyReviewStrings.monthYear(r.month),
                trailing: r.averageRating == null
                    ? null
                    : Text(
                        MonthlyReviewStrings.average(r.averageRating!),
                        style: ds.type.label.copyWith(color: ds.colors.inkMuted),
                      ),
                onTap: () {
                  context.read<MonthlyReviewCubit>().selectMonth(r.month);
                  Navigator.of(context).pop();
                },
                child: _ArchiveBody(review: r, state: state),
              ),
              SizedBox(height: ds.space.x3),
            ],
          ],
        );
      },
    ),
  );
}

class _ArchiveBody extends StatelessWidget {
  const _ArchiveBody({required this.review, required this.state});

  final MonthlyReview review;
  final MonthlyReviewState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ratings = [
      for (final a in state.allAreas)
        if (review.ratings[a.id] case final v?) MonthlyReviewStrings.archiveRating(a.nameAr, v),
    ];
    final muted = ds.type.body.copyWith(color: ds.colors.inkMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ratings.isNotEmpty) Text(ratings.join(' · '), style: muted),
        if ((review.best ?? '').isNotEmpty) ...[
          SizedBox(height: ds.space.x2),
          Text(MonthlyReviewStrings.best, style: ds.type.label),
          Text(review.best!, style: ds.type.body),
        ],
        if ((review.oneChange ?? '').isNotEmpty) ...[
          SizedBox(height: ds.space.x2),
          Text(MonthlyReviewStrings.oneChange, style: ds.type.label),
          Text(review.oneChange!, style: ds.type.body),
        ],
      ],
    );
  }
}
