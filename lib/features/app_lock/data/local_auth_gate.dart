import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../domain/biometric_gate.dart';

/// [BiometricGate] over `local_auth`. Device credential (PIN / pattern) is
/// allowed as a fallback, like the phone's own lock screen: a failed
/// fingerprint must never lock the owner out of his own data.
class LocalAuthGate implements BiometricGate {
  LocalAuthGate([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      debugPrint('LocalAuthGate.isAvailable: $e');
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (e) {
      // LocalAuthException: lockout, no hardware, activity not a
      // FragmentActivity, ... The lock screen keeps its "unlock" button.
      debugPrint('LocalAuthGate.authenticate: $e');
      return false;
    }
  }
}
