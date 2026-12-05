import 'package:flutter/widgets.dart';

import '../tokens/tokens.dart';

/// Motion durations already adjusted for "reduce motion"
/// (`MediaQuery.disableAnimations`): every animation collapses to a quick
/// fade of at most `fast` (120 ms) when the OS asks for less motion.
extension DsMotionX on BuildContext {
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  Duration get motionFast => _resolve((m) => m.fast);
  Duration get motionBase => _resolve((m) => m.base);
  Duration get motionSlow => _resolve((m) => m.slow);
  Duration get motionPulse => _resolve((m) => m.pulse);

  Duration _resolve(Duration Function(YawmiMotion m) pick) {
    final m = ds.motion;
    return m.resolve(this, pick(m));
  }
}
