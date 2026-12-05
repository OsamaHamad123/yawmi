import 'dart:async';

import 'package:flutter/services.dart';

/// Haptic vocabulary of the app (brand spec §9, UX §3). No sounds, ever.
///
/// | event                                   | call            |
/// |-----------------------------------------|-----------------|
/// | +1 on a counter, chip pick, keypad key  | [selection]     |
/// | log a prayer / gym / save an expense    | [log]           |
/// | 5/5 prayers, item done, review finished | [success]       |
/// | long-press that opens a sheet           | [longPress]     |
///
/// [enabled] is the user's "vibration" setting; the settings screen sets it
/// at startup. Errors never vibrate hard: show a clear message instead.
abstract final class DsHaptics {
  static bool enabled = true;

  static void selection() => _play(HapticFeedback.selectionClick);

  static void log() => _play(HapticFeedback.lightImpact);

  /// Medium, then light after 80 ms: one "success pulse".
  static void success() {
    if (!enabled) return;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      Future<void>.delayed(
        const Duration(milliseconds: 80),
        HapticFeedback.lightImpact,
      ),
    );
  }

  static void longPress() => _play(HapticFeedback.heavyImpact);

  static void _play(Future<void> Function() f) {
    if (enabled) unawaited(f());
  }
}

/// Which haptic a component plays on its main action.
enum DsHaptic {
  none,
  selection,
  log,
  success;

  void play() => switch (this) {
    DsHaptic.none => null,
    DsHaptic.selection => DsHaptics.selection(),
    DsHaptic.log => DsHaptics.log(),
    DsHaptic.success => DsHaptics.success(),
  };
}
