import 'dart:async';

import 'package:flutter/widgets.dart';

import 'clock.dart';
import 'local_date.dart';

/// "Today" as the app sees it, at a given moment.
@immutable
class DayInfo {
  const DayInfo({required this.calendar, required this.logical});

  factory DayInfo.at(DateTime now, {int? boundaryHour}) => DayInfo(
    calendar: LocalDate.fromDateTime(now),
    logical: LocalDate.logical(now, boundaryHour: boundaryHour),
  );

  /// The date on the wall calendar (changes at midnight).
  final LocalDate calendar;

  /// The date the user is "living" (changes at the 05:00 boundary: 01:00 is
  /// still last night).
  final LocalDate logical;

  @override
  bool operator ==(Object other) =>
      other is DayInfo && other.calendar == calendar && other.logical == logical;

  @override
  int get hashCode => Object.hash(calendar, logical);

  @override
  String toString() => 'DayInfo(calendar: $calendar, logical: $logical)';
}

/// Tells listeners when the calendar day or the logical day changes, while
/// the app is open (a timer armed for the next midnight / 05:00) and when it
/// comes back from the background (the timer may not have fired while the
/// phone slept).
///
/// Cubits subscribe to [changes] and decide what to do (Today moves to the
/// new day, Week recomputes the program week, …). The timers and the
/// lifecycle listener only run while somebody listens.
class DayClock {
  DayClock({
    // Private named parameter: callers still write `clock:`.
    this._clock = const SystemClock(),
    this._boundaryHour,
    this.listenToLifecycle = true,
  }) {
    _changes = StreamController<DayInfo>.broadcast(onListen: _start, onCancel: _stop);
  }

  final Clock _clock;
  final int? _boundaryHour;

  /// Fixed by the constructor, else the user's setting
  /// ([LocalDate.boundaryHour]) read on every check.
  int get boundaryHour => _boundaryHour ?? LocalDate.boundaryHour;
  final bool listenToLifecycle;
  DayInfo? _last;
  late final StreamController<DayInfo> _changes;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  DayInfo get current => DayInfo.at(_clock.now(), boundaryHour: boundaryHour);

  /// Emits the new [DayInfo] each time the calendar or logical date changes.
  Stream<DayInfo> get changes => _changes.stream;

  /// Re-reads the clock; emits if the day changed since the last check.
  /// Call it on app resume / periodic ticks; it is cheap and idempotent.
  void check() {
    final now = current;
    final last = _last;
    _last = now;
    // The first check (when the first listener subscribes) sets the baseline.
    if (last != null && now != last && !_changes.isClosed) _changes.add(now);
    if (_changes.hasListener) _arm();
  }

  void _start() {
    if (listenToLifecycle) {
      _lifecycle = AppLifecycleListener(onResume: check);
    }
    check();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  /// Arms one timer for whichever comes first: next midnight or the next
  /// logical-day boundary. Built from calendar fields, so it is right on DST
  /// nights (no `add(Duration(days: 1))`).
  void _arm() {
    _timer?.cancel();
    final now = _clock.now();
    // +1s so the clock is surely past the edge when we re-check.
    _timer = Timer(nextEdge(now, boundaryHour).difference(now) + const Duration(seconds: 1), check);
  }

  /// The next moment the calendar or logical date changes after [now].
  @visibleForTesting
  static DateTime nextEdge(DateTime now, int boundaryHour) {
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final boundaryToday = DateTime(now.year, now.month, now.day, boundaryHour);
    final boundary = now.isBefore(boundaryToday)
        ? boundaryToday
        : DateTime(now.year, now.month, now.day + 1, boundaryHour);
    return boundary.isBefore(midnight) ? boundary : midnight;
  }

  void dispose() {
    _stop();
    unawaited(_changes.close());
  }
}
