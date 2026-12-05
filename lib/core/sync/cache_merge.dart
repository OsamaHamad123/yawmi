/// What to write into the cache after pulling a complete server snapshot of
/// some slice (one date, a date range, one week, …).
typedef CacheMerge = ({Map<String, Map<String, dynamic>> put, Set<String> delete});

/// Merges a server snapshot of a slice into the cache.
///
/// * Rows with an unsent local write ([pending]) are left alone: the local
///   copy is newer than the server's.
/// * Rows that were cached when the fetch started ([cachedBefore]) but are
///   missing on the server were deleted elsewhere (another device, Claude,
///   the SQL editor) and are removed locally — unless they are pending.
///   Rows cached *after* the fetch started are never removed, so an add that
///   raced the request (and was already flushed) cannot vanish.
CacheMerge mergeServerSlice({
  required Map<String, Map<String, dynamic>> server,
  required Iterable<String> cachedBefore,
  required Set<String> pending,
}) =>
    (
      put: {
        for (final e in server.entries)
          if (!pending.contains(e.key)) e.key: e.value,
      },
      delete: {
        for (final id in cachedBefore)
          if (!server.containsKey(id) && !pending.contains(id)) id,
      },
    );

/// The columns of [next] that differ from [previous] (missing = changed).
/// Used to send field-level patches instead of whole rows, so two devices
/// (or Claude) editing different columns of the same row don't overwrite
/// each other.
Map<String, dynamic> changedColumns(
  Map<String, dynamic>? previous,
  Map<String, dynamic> next,
) {
  if (previous == null) return Map.of(next);
  return {
    for (final e in next.entries)
      if (!previous.containsKey(e.key) || !_sameValue(previous[e.key], e.value))
        e.key: e.value,
  };
}

/// `==` plus element-wise lists (JSON arrays, e.g. `days.late_prayers`):
/// two decoded `[]` are not `==` in Dart.
bool _sameValue(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  return a == b;
}
