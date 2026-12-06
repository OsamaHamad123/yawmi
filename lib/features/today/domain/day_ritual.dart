import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/utils/dates.dart';
import 'main_task_slot.dart';

export 'main_task_slot.dart';

/// Whether the evening "Shutdown + Tomorrow card" (02-features E2) was done
/// (or skipped) for a logical day. Device-only on purpose: it only decides
/// whether to show the card and the "بطاقة بكرة" line of the 21:30 nudge;
/// what the ritual *writes* (main task, energy) lives in `days` and syncs.
abstract interface class ShutdownLog {
  bool isDone(DateTime logicalDate);
  Future<void> markDone(DateTime logicalDate);
}

/// For tests and as a fallback when no store is wired.
class InMemoryShutdownLog implements ShutdownLog {
  final _done = <String>{};

  @override
  bool isDone(DateTime logicalDate) => _done.contains(Dates.key(logicalDate));

  @override
  Future<void> markDone(DateTime logicalDate) async => _done.add(Dates.key(logicalDate));
}

/// What the user answered in the evening ritual. Every answer is optional:
/// null = skipped (the ritual must never feel like a form).
class ShutdownAnswers extends Equatable {
  const ShutdownAnswers({
    this.todayDone,
    this.tomorrowTask,
    this.tomorrowSlot,
    this.energy,
    this.note,
  });

  /// Did today's main task get done? Null = no main task / not answered.
  final bool? todayDone;

  /// Tomorrow's one main task (already cleaned by [DayRitual.cleanTask]).
  final String? tomorrowTask;

  /// When tomorrow's task gets done (a reminder fires then); null = no time.
  final MainTaskSlot? tomorrowSlot;

  /// 1..5, null = skipped.
  final int? energy;

  /// One line about today (`days.note`); null = skipped. The note lives in
  /// the ritual on the live day (Today shows it only on past days).
  final String? note;

  @override
  List<Object?> get props => [todayDone, tomorrowTask, tomorrowSlot, energy, note];
}

/// Pure rules of the evening ritual and the day's main task.
abstract final class DayRitual {
  /// The Tomorrow card shows from 20:00, or from Isha if that is later
  /// (summer), until the 05:00 logical-day boundary. Never before Isha: the
  /// last prayer of the day comes first, the shutdown closes the day.
  static const eveningHour = 20;

  static bool isShutdownTime(DateTime now, DateTime isha) {
    final start = _sinceBoundary(isha.hour, isha.minute);
    final evening = _sinceBoundary(eveningHour, 0);
    return _sinceBoundary(now.hour, now.minute) >= (start > evening ? start : evening);
  }

  /// Done when the user finished / skipped it on this device, or when
  /// tomorrow's main task already exists (written on another device, or
  /// set straight from Today).
  static bool shutdownDone({required bool logged, required DayLog tomorrow}) =>
      logged || (tomorrow.mainTask?.isNotEmpty ?? false);

  /// One line: newlines collapsed, trimmed, capped. Empty → null (= clear).
  static String? cleanTask(String? raw) {
    final line = raw?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
    if (line.isEmpty) return null;
    return line.length > DayLog.mainTaskMaxLength
        ? line.substring(0, DayLog.mainTaskMaxLength).trimRight()
        : line;
  }

  /// A note is free text (it may have line breaks); only trimmed.
  static String? cleanNote(String? raw) {
    final t = raw?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  static int? clampEnergy(int? v) => v?.clamp(1, 5);

  /// Sets the main task; a *different* task starts undone.
  static DayLog withMainTask(DayLog d, String? task) =>
      d.copyWith(mainTask: task, mainTaskDone: task != d.mainTask ? false : d.mainTaskDone);

  static int _sinceBoundary(int h, int m) =>
      (h * 60 + m - Dates.logicalDayStartHour * 60) % (24 * 60);
}
