import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../money/domain/money_repository.dart';
import '../../stats/domain/sleep_target.dart';
import '../../stats/domain/stats_repository.dart';
import '../domain/insights_engine.dart';

class InsightsState extends Equatable {
  const InsightsState({this.loading = true, this.insights = const []});

  final bool loading;
  final List<Insight> insights;

  @override
  List<Object?> get props => [loading, insights];
}

/// Feeds the Stats "الخلاصة" card. Cache first, one refresh, then follows
/// the `days` cache (a prayer logged on Today updates it).
class InsightsCubit extends Cubit<InsightsState> {
  InsightsCubit(
    this._days, {
    this._money,
    PersonalTargets Function()? targets,
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 200),
  }) : _targets = targets ?? (() => const PersonalTargets()),
       _today = today ?? Dates.today,
       _debounceTime = refreshDebounce,
       super(const InsightsState());

  final StatsRepository _days;
  final MoneyRepository? _money;
  final PersonalTargets Function() _targets;
  final DateTime Function() _today;
  final Duration _debounceTime;
  StreamSubscription<void>? _sub;
  Timer? _debounce;

  /// 14 days of comparison + the night before them.
  static const window = 15;

  DateTime get _from => Dates.addDays(_today(), -window);

  Future<void> load() async {
    _emit(loading: true);
    _sub ??= _days.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(_debounceTime, () => _emit(loading: state.loading));
    });
    try {
      await Future.wait<Object?>([
        _days.refreshDays(_from, _today()),
        ?_money?.refreshExpenses(_from, _today()),
      ]);
    } catch (_) {
      // The cache is what we have.
    }
    _emit(loading: false);
  }

  void _emit({required bool loading}) {
    if (isClosed) return;
    final today = _today();
    emit(
      InsightsState(
        loading: loading,
        insights: InsightsEngine.compute(
          days: _days.cachedDays(_from, today),
          expenses: _money?.cachedExpenses(_from, today) ?? const [],
          today: today,
          targets: _targets(),
          rate: _money?.usdEgpRate,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
