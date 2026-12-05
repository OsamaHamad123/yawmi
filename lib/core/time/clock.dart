/// Injectable "now". Production uses [SystemClock]; tests pass a fixed or
/// hand-advanced clock so midnight, 05:00 and DST switches are reproducible.
abstract interface class Clock {
  DateTime now();
}

final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock backed by a function, e.g. `FunctionClock(() => fakeNow)`.
final class FunctionClock implements Clock {
  const FunctionClock(this._now);

  final DateTime Function() _now;

  @override
  DateTime now() => _now();
}
