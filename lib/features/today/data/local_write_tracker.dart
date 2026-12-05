/// Remembers when each cache key was last written locally.
///
/// A network fetch that started BEFORE a local write must not overwrite that
/// write in the cache (the server copy is older than the optimistic edit).
class LocalWriteTracker {
  final Map<String, int> _lastWrite = {};
  int _tick = 0;

  /// A monotonically increasing token; take one before a fetch starts.
  int mark() => ++_tick;

  void touched(String key) => _lastWrite[key] = mark();

  /// True if [key] was written locally after [since] was taken.
  bool writtenSince(String key, int since) => (_lastWrite[key] ?? 0) > since;
}
