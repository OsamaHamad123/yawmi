import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../domain/comeback.dart';
import '../domain/comeback_repository.dart';

class ComebackState extends Equatable {
  const ComebackState({this.offer, this.daysLeft = 0, this.quranPages = 0, this.gymDays = 0});

  /// "Welcome back" to show, or null.
  final ComebackOffer? offer;

  /// > 0 while a comeback week runs (Today shows the hint).
  final int daysLeft;

  /// This week's halved targets (only meaningful while [inWeek]).
  final int quranPages;
  final int gymDays;

  bool get inWeek => daysLeft > 0;

  @override
  List<Object?> get props => [offer, daysLeft, quranPages, gymDays];
}

/// Comeback flow (D3): the no-blame welcome after 3+ quiet days, and the
/// one-tap "half the amount for a week".
class ComebackCubit extends Cubit<ComebackState> {
  ComebackCubit(this._repo, {DateTime Function()? today})
    : _today = today ?? Dates.today,
      super(const ComebackState());

  final ComebackRepository _repo;
  final DateTime Function() _today;

  void load() {
    if (isClosed) return;
    final today = Dates.dateOnly(_today());
    final week = _repo.week();
    final lastLogged = ComebackDetector.lastLoggedBefore(
      days: _repo.cachedDays(),
      expenseDates: _repo.cachedExpenseDates(),
      today: today,
    );
    final t = _repo.targets();
    emit(
      ComebackState(
        offer: ComebackDetector.offer(
          lastLoggedOn: lastLogged,
          today: today,
          answeredFor: _repo.answeredFor(),
          week: week,
        ),
        daysLeft: week?.daysLeft(today) ?? 0,
        quranPages: ComebackWeek.half(t.quranPages),
        gymDays: ComebackWeek.half(t.gymDays),
      ),
    );
  }

  /// "يلا، نص الكمية": starts the 7-day comeback week today.
  Future<void> accept() async {
    final offer = state.offer;
    if (offer != null) await _repo.setAnsweredFor(Dates.key(offer.lastLoggedOn));
    await _repo.startWeek(Dates.dateOnly(_today()));
    load();
  }

  /// "لا، كمّل عادي": no week, and no new offer for this same gap.
  Future<void> decline() async {
    final offer = state.offer;
    if (offer != null) await _repo.setAnsweredFor(Dates.key(offer.lastLoggedOn));
    load();
  }

  /// Back to the normal targets before the 7 days are over.
  Future<void> endWeek() async {
    await _repo.endWeek();
    load();
  }
}
