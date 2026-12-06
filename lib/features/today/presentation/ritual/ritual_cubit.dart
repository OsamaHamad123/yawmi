import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/day_ritual.dart';

/// The steps of the evening ritual (02-features E2), in order.
enum RitualStep {
  /// "المهمة الأساسية اتعملت؟" (only when today has a main task).
  todayDone,

  /// "شو أهم شي بكرة؟": one line, or a pick from this week's open items.
  tomorrow,

  /// Optional energy 1..5 (B10) + one line about today (B11).
  energy,
}

class RitualState extends Equatable {
  const RitualState({
    required this.steps,
    this.index = 0,
    this.todayTask,
    this.todayDone,
    this.tomorrowTask = '',
    this.tomorrowSlot,
    this.ideas = const [],
    this.energy,
    this.note = '',
    this.saving = false,
    this.finished = false,
  });

  final List<RitualStep> steps;
  final int index;
  final String? todayTask;
  final bool? todayDone;

  /// Draft of tomorrow's main task (raw text; cleaned on finish).
  final String tomorrowTask;

  /// When tomorrow's task gets done; null = no time picked.
  final MainTaskSlot? tomorrowSlot;
  final List<String> ideas;
  final int? energy;

  /// Draft of today's one-line note (raw text; cleaned on finish).
  final String note;
  final bool saving;
  final bool finished;

  RitualStep get step => steps[index];
  bool get isFirst => index == 0;
  bool get isLast => index == steps.length - 1;

  RitualState copyWith({
    int? index,
    bool? todayDone,
    String? tomorrowTask,
    MainTaskSlot? Function()? tomorrowSlot,
    int? Function()? energy,
    String? note,
    bool? saving,
    bool? finished,
  }) => RitualState(
    steps: steps,
    index: index ?? this.index,
    todayTask: todayTask,
    todayDone: todayDone ?? this.todayDone,
    tomorrowTask: tomorrowTask ?? this.tomorrowTask,
    tomorrowSlot: tomorrowSlot != null ? tomorrowSlot() : this.tomorrowSlot,
    ideas: ideas,
    energy: energy != null ? energy() : this.energy,
    note: note ?? this.note,
    saving: saving ?? this.saving,
    finished: finished ?? this.finished,
  );

  @override
  List<Object?> get props => [
    steps,
    index,
    todayTask,
    todayDone,
    tomorrowTask,
    tomorrowSlot,
    ideas,
    energy,
    note,
    saving,
    finished,
  ];
}

/// Drives the Shutdown sheet: a 2–3 step flow where every answer is
/// optional. It only collects answers; [onFinish] (TodayCubit's
/// `completeShutdown`) writes them, so this cubit has no repositories.
class RitualCubit extends Cubit<RitualState> {
  RitualCubit({
    required this._onFinish,
    String? todayTask,
    bool todayDone = false,
    String? tomorrowTask,
    int? energy,
    String? note,
    List<String> ideas = const [],
    this.offerCatchUp = false,
  }) : super(
         RitualState(
           steps: [
             if (todayTask != null) RitualStep.todayDone,
             RitualStep.tomorrow,
             RitualStep.energy,
           ],
           todayTask: todayTask,
           // Already checked off on Today: start from that answer.
           todayDone: todayTask != null && todayDone ? true : null,
           tomorrowTask: tomorrowTask ?? '',
           // Tomorrow's task (if any) is already written; don't offer it twice.
           ideas: ideas.where((i) => i != tomorrowTask).toList(),
           energy: energy,
           note: note ?? '',
         ),
       );

  final Future<void> Function(ShutdownAnswers answers) _onFinish;

  /// Something is still unlogged today: the sheet offers the nightly
  /// catch-up ("سجّل اللي فاتك") before the questions.
  final bool offerCatchUp;

  /// Set when the user picked the catch-up; the sheet closes and the
  /// caller opens it.
  bool catchUpRequested = false;

  void requestCatchUp() => catchUpRequested = true;

  /// Step 1: answering moves on by itself (one tap per step).
  void answerToday({required bool done}) {
    emit(state.copyWith(todayDone: done));
    next();
  }

  void setTomorrow(String text) => emit(state.copyWith(tomorrowTask: text));

  void pickIdea(String idea) => emit(state.copyWith(tomorrowTask: idea));

  /// Tapping the picked slot again clears it (it is optional).
  void setSlot(MainTaskSlot slot) =>
      emit(state.copyWith(tomorrowSlot: () => state.tomorrowSlot == slot ? null : slot));

  /// Tapping the selected value again clears it (it is optional).
  void setEnergy(int value) =>
      emit(state.copyWith(energy: () => state.energy == value ? null : value));

  void setNote(String text) => emit(state.copyWith(note: text));

  void next() {
    if (!state.isLast) emit(state.copyWith(index: state.index + 1));
  }

  void back() {
    if (!state.isFirst) emit(state.copyWith(index: state.index - 1));
  }

  ShutdownAnswers get answers => ShutdownAnswers(
    todayDone: state.todayDone,
    tomorrowTask: DayRitual.cleanTask(state.tomorrowTask),
    // A time without a task means nothing.
    tomorrowSlot: DayRitual.cleanTask(state.tomorrowTask) == null ? null : state.tomorrowSlot,
    energy: state.energy,
    note: DayRitual.cleanNote(state.note),
  );

  /// Saves (once) and marks the flow finished.
  Future<ShutdownAnswers?> finish() async {
    if (state.saving || state.finished) return null;
    emit(state.copyWith(saving: true));
    final a = answers;
    try {
      await _onFinish(a);
    } finally {
      if (!isClosed) emit(state.copyWith(saving: false, finished: true));
    }
    return a;
  }
}
