import 'package:equatable/equatable.dart';

import '../../../core/program/area.dart';
import '../domain/month_numbers.dart';
import '../domain/monthly_review.dart';

enum MonthlyReviewStatus { loading, editing, saving, saved }

class MonthlyReviewState extends Equatable {
  const MonthlyReviewState({
    this.status = MonthlyReviewStatus.loading,
    this.month,
    this.choices = const [],
    this.numbers,
    this.areas = const [],
    this.allAreas = const [],
    this.draft,
    this.wasSaved = false,
    this.archive = const [],
  });

  final MonthlyReviewStatus status;

  /// First day of the month being reviewed.
  final DateTime? month;

  /// Months the page offers (previous / this), oldest first.
  final List<DateTime> choices;
  final MonthNumbers? numbers;

  /// Areas active that month, in plan order: the ones to rate.
  final List<Area> areas;

  /// Every area, for names in the archive.
  final List<Area> allAreas;
  final MonthlyReview? draft;

  /// A review for [month] already exists on the device.
  final bool wasSaved;

  /// Saved reviews, newest month first.
  final List<MonthlyReview> archive;

  bool get canSave => draft != null && !draft!.isEmpty && status == MonthlyReviewStatus.editing;

  MonthlyReviewState copyWith({
    MonthlyReviewStatus? status,
    MonthlyReview? draft,
    bool? wasSaved,
    List<MonthlyReview>? archive,
  }) => MonthlyReviewState(
    status: status ?? this.status,
    month: month,
    choices: choices,
    numbers: numbers,
    areas: areas,
    allAreas: allAreas,
    draft: draft ?? this.draft,
    wasSaved: wasSaved ?? this.wasSaved,
    archive: archive ?? this.archive,
  );

  @override
  List<Object?> get props => [
    status,
    month,
    choices,
    numbers,
    areas,
    allAreas,
    draft,
    wasSaved,
    archive,
  ];
}
