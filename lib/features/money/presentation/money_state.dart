import 'package:equatable/equatable.dart';

import '../../../core/models/income.dart';
import '../domain/money_calculator.dart';

enum MoneyStatus { loading, ready }

class MoneyState extends Equatable {
  const MoneyState({
    this.status = MoneyStatus.loading,
    this.overview,
    this.income = const [],
  });

  final MoneyStatus status;
  final MoneyOverview? overview;

  /// Income of this month + last 30 days, newest first.
  final List<Income> income;

  MoneyState copyWith({MoneyStatus? status, MoneyOverview? overview, List<Income>? income}) =>
      MoneyState(
        status: status ?? this.status,
        overview: overview ?? this.overview,
        income: income ?? this.income,
      );

  @override
  List<Object?> get props => [status, overview, income];
}
