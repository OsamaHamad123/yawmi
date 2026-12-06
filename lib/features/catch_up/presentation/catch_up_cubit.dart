import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../today/presentation/today_cubit.dart';
import '../domain/catch_up_plan.dart';

/// The answers a card takes. Swipe right = [yes], left = [no], up = [late]
/// (prayer cards only); each also has a visible button.
enum CatchUpChoice { yes, no, late }

/// What the catch-up would ask about [TodayCubit.ritualDate] right now.
/// Also used by the 21:30 nudge to pick catch-up vs the ritual.
List<CatchUpItem> pendingCatchUp(TodayCubit today) {
  final date = today.ritualDate;
  final day = today.dayOn(date);
  final targets = today.targetsFor(date);
  final recent = [for (var i = 1; i <= 7; i++) today.dayOn(Dates.addDays(date, -i))];
  return CatchUpPlan.build(
    day: day,
    statuses: today.statusesOn(date),
    gymDay: targets.isGymDay(date),
    usualPages: CatchUpPlan.usualPages(
      recent.map((d) => d.quranPages),
      fallback: targets.quranPages,
    ),
    usualWake: CatchUpPlan.usualTime(recent.map((d) => d.wakeAt)),
  );
}

class CatchUpState extends Equatable {
  const CatchUpState({required this.items, this.index = 0, this.saved = 0});

  final List<CatchUpItem> items;

  /// The card on top; == items.length when every card is answered.
  final int index;

  /// How many answers wrote something (for the done screen).
  final int saved;

  bool get done => index >= items.length;
  CatchUpItem? get current => done ? null : items[index];

  CatchUpState copyWith({int? index, int? saved}) =>
      CatchUpState(items: items, index: index ?? this.index, saved: saved ?? this.saved);

  @override
  List<Object?> get props => [items, index, saved];
}

/// Walks the cards and writes each answer through the shared
/// [TodayCubit] (so Today updates at once and the write takes the normal
/// cache + sync path). "رجوع" undoes the last answer.
class CatchUpCubit extends Cubit<CatchUpState> {
  CatchUpCubit(this._today)
    : date = _today.ritualDate,
      super(CatchUpState(items: pendingCatchUp(_today)));

  final TodayCubit _today;

  /// The logical day being caught up (fixed when the stack opens).
  final DateTime date;

  /// One undo per answered card (null = the answer wrote nothing).
  final _undo = <Future<void> Function()?>[];

  /// A write in flight: a double tap must not answer the next card too.
  bool _busy = false;

  Future<void> answer(CatchUpChoice choice) async {
    final item = state.current;
    if (item == null || _busy) return;
    _busy = true;
    try {
      _advance(await _write(item, choice));
    } finally {
      _busy = false;
    }
  }

  /// "وقت تاني" on the wake card.
  Future<void> answerWake(int hour, int minute) async {
    if (state.current is! CatchUpWake || _busy) return;
    _busy = true;
    try {
      _advance(await _wake(hour * 60 + minute));
    } finally {
      _busy = false;
    }
  }

  void _advance(Future<void> Function()? undo) {
    if (isClosed) return;
    _undo.add(undo);
    emit(state.copyWith(index: state.index + 1, saved: state.saved + (undo == null ? 0 : 1)));
  }

  /// Undoes the last answer and shows its card again.
  Future<void> back() async {
    if (_undo.isEmpty || isClosed || _busy) return;
    final undo = _undo.removeLast();
    emit(state.copyWith(index: state.index - 1, saved: state.saved - (undo == null ? 0 : 1)));
    await undo?.call();
  }

  bool get canGoBack => _undo.isNotEmpty;

  Future<Future<void> Function()?> _write(CatchUpItem item, CatchUpChoice c) async {
    final t = _today;
    final on = date;
    switch (item) {
      case CatchUpPrayer(:final prayer):
        if (c == CatchUpChoice.no) return null;
        await t.setPrayer(prayer, done: true, late: c == CatchUpChoice.late, on: on);
        return () => t.setPrayer(prayer, done: false, on: on);
      case CatchUpQuran(:final usualPages):
        if (c == CatchUpChoice.no) return null;
        await t.addQuran(usualPages, on: on);
        return () => t.addQuran(-usualPages, on: on);
      case CatchUpGym():
        if (c == CatchUpChoice.no) return null;
        await t.setGym(done: true, on: on);
        return () => t.setGym(done: false, on: on);
      case CatchUpWake(:final usual):
        if (c == CatchUpChoice.no || usual == null) return null;
        return _wake(usual);
      case CatchUpMainTask():
        final before = t.dayOn(on).mainTaskDone;
        final done = c != CatchUpChoice.no;
        if (done == before) return null;
        await t.setMainTaskDone(done: done, on: on);
        return () => t.setMainTaskDone(done: before, on: on);
    }
  }

  Future<Future<void> Function()> _wake(int minutes) async {
    final t = _today;
    final on = date;
    final before = t.dayOn(on).wakeAt;
    final at = DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60);
    await t.setWakeRaw(Dates.timeKey(at), on: on);
    return () => t.setWakeRaw(before, on: on);
  }

  @override
  Future<void> close() {
    _undo.clear();
    return super.close();
  }
}
