import 'package:supabase_flutter/supabase_flutter.dart';

/// What the SyncQueue should do with an op that failed.
enum SyncErrorKind {
  /// Temporary (offline, timeout, 5xx, 429, DB busy): keep it, back off,
  /// try again. Never dropped.
  transient,

  /// The session/JWT expired: refresh the session, then try again.
  auth,

  /// The server will reject this op forever (constraint, bad value, RLS,
  /// unknown column). Moved to the dead-letter box so the queue can move on
  /// and the user can still see/retry it.
  permanent,

  /// Not recognised. Retried, but only up to a cap, so an unknown permanent
  /// error cannot block every later write forever.
  unknown,
}

/// Maps an exception from a Supabase write to a [SyncErrorKind].
///
/// `PostgrestException.code` is either a Postgres SQLSTATE (`23505`), a
/// PostgREST code (`PGRST301`), or — when the body is not PostgREST JSON
/// (gateway, rate limiter) — the HTTP status as text (`503`).
SyncErrorKind classifySyncError(Object error) {
  if (error is AuthException) {
    // Refresh failed. Usually offline; if the refresh token is revoked the
    // user gets bounced to sign-in and the op waits for them.
    return SyncErrorKind.transient;
  }
  if (error is! PostgrestException) {
    // SocketException, ClientException, TimeoutException, …: network.
    return SyncErrorKind.transient;
  }
  final code = error.code;
  if (code == null || code.isEmpty || code == 'null') return SyncErrorKind.transient;

  final http = int.tryParse(code);
  if (http != null && code.length == 3) return _classifyHttp(http);

  if (code.startsWith('PGRST')) return _classifyPostgrest(code);
  return _classifySqlState(code);
}

SyncErrorKind _classifyHttp(int status) {
  if (status == 401 || status == 403) return SyncErrorKind.auth;
  if (status == 408 || status == 425 || status == 429) return SyncErrorKind.transient;
  if (status >= 500) return SyncErrorKind.transient;
  if (status >= 400) return SyncErrorKind.permanent;
  return SyncErrorKind.unknown;
}

SyncErrorKind _classifyPostgrest(String code) {
  // PGRST3xx: JWT missing/invalid/expired.
  if (code.startsWith('PGRST3')) return SyncErrorKind.auth;
  // PGRST0xx: PostgREST could not reach Postgres / timed out / schema cache
  // reloading. All temporary.
  if (code.startsWith('PGRST0')) return SyncErrorKind.transient;
  // PGRST1xx (bad request) and PGRST2xx (unknown table/column/function):
  // resending the same payload can never work.
  if (code.startsWith('PGRST1') || code.startsWith('PGRST2')) return SyncErrorKind.permanent;
  return SyncErrorKind.unknown;
}

SyncErrorKind _classifySqlState(String code) {
  if (code.length != 5) return SyncErrorKind.unknown;
  final cls = code.substring(0, 2);
  switch (cls) {
    case '08': // connection exception
    case '40': // serialization failure / deadlock
    case '53': // insufficient resources
    case '55': // lock not available
    case '57': // statement timeout, admin shutdown
    case '58': // system error
    case 'XX': // internal error
      return SyncErrorKind.transient;
    case '22': // data exception (bad uuid, out of range, …)
    case '23': // integrity constraint (check, not null, fk, unique)
    case '42': // syntax / undefined column / insufficient privilege (RLS)
    case 'P0': // raised by a trigger
      return SyncErrorKind.permanent;
  }
  return SyncErrorKind.unknown;
}

/// True when the server does not know a column we sent: PostgREST's
/// schema cache says so (`PGRST204`), or Postgres itself (`42703`).
/// A whole missing table counts too (`PGRST205`, `42P01`): a new table's
/// rows are tagged with one of its columns, so "table not created yet" is
/// the same situation as "column not added yet".
/// Used to park ops that write a column whose migration is not applied yet
/// (see `SyncQueue.upsert(requiresColumn:)`).
bool isMissingColumnError(Object error) =>
    error is PostgrestException &&
    const {'PGRST204', '42703', 'PGRST205', '42P01'}.contains(error.code);
