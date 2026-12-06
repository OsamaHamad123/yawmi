import 'dart:async';

import '../../../core/storage/local_store.dart';
import '../domain/first_open_log.dart';

/// [FirstOpenLog] in the `settings` box: one key with the latest first
/// open as a local ISO date-time, overwritten each morning.
class LocalFirstOpenLog implements FirstOpenLog {
  LocalFirstOpenLog(this._store, {required this._isForeground});

  final LocalStore _store;

  /// Only a foreground open counts: the Today page ticks every minute and
  /// may keep ticking in the background through Fajr while he sleeps.
  final bool Function() _isForeground;

  static const key = 'detect.first_open';

  @override
  DateTime? firstOpenAfter(DateTime now, DateTime fajr) {
    final raw = _store.getString(key);
    final r = FirstOpenRule.decide(
      stored: raw == null ? null : DateTime.tryParse(raw),
      now: now,
      fajr: fajr,
      foreground: _isForeground(),
    );
    if (r.record) unawaited(_store.setString(key, now.toIso8601String()));
    return r.answer;
  }
}
