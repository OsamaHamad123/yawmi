import 'dart:async';
import 'dart:convert';

import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/focus/domain/focus_notifier.dart';
import 'package:yawmi/features/focus/domain/focus_session.dart';
import 'package:yawmi/features/focus/domain/focus_store.dart';
import 'package:yawmi/features/focus/presentation/focus_cubit.dart';

/// In-memory [FocusStore] that round-trips through JSON strings, like the
/// Hive box does, so "kill + restore" is exercised for real.
class MemoryFocusStore implements FocusStore {
  String? raw;
  final lines = <String>[];

  @override
  FocusSession? load() => raw == null
      ? null
      : FocusSession.fromJson(jsonDecode(raw!) as Map<String, dynamic>);

  @override
  Future<void> save(FocusSession session) async =>
      raw = jsonEncode(session.toJson());

  @override
  Future<void> clear() async => raw = null;

  @override
  List<String> distractions() => List.unmodifiable(lines);

  @override
  Future<void> addDistraction(String line) async => lines.add(line);

  @override
  Future<void> clearDistractions() async => lines.clear();
}

class RecordingNotifier implements FocusNotifier {
  final calls = <String>[];

  @override
  Future<void> showRunning(FocusSession session) async => calls.add('running');
  @override
  Future<void> showPaused(FocusSession session) async => calls.add('paused');
  @override
  Future<void> showDone(FocusSession session) async => calls.add('done');
  @override
  Future<void> clear() async => calls.add('clear');
}

/// Timer that never fires: tests call `tick()` by hand.
class _IdleTimer implements Timer {
  bool _active = true;
  @override
  void cancel() => _active = false;
  @override
  bool get isActive => _active;
  @override
  int get tick => 0;
}

/// Everything a FocusCubit needs, with a hand-moved clock and a fake
/// `days.focus_sessions` (what TodayCubit.addFocus would write).
class FocusFixture {
  FocusFixture({DateTime? now, this.week = 5})
    : now = now ?? DateTime(2027, 1, 4, 9);

  DateTime now;
  int week;
  final store = MemoryFocusStore();
  final notifier = RecordingNotifier();
  final sessions = <String, int>{};
  int tickers = 0;

  void advance(Duration d) => now = now.add(d);

  int sessionsOn(DateTime d) => sessions[Dates.key(d)] ?? 0;

  /// A new cubit over the same store: what an app restart looks like.
  FocusCubit build() => FocusCubit(
    store: store,
    notifier: notifier,
    logSession: (date) async {
      final key = Dates.key(date);
      return sessions[key] = (sessions[key] ?? 0) + 1;
    },
    sessionsOn: sessionsOn,
    weekOf: (_) => week,
    clock: FunctionClock(() => now),
    ticker: (_, _) {
      tickers++;
      return _IdleTimer();
    },
  );
}
