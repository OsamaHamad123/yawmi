/// The device's own unlock (fingerprint / face, falling back to the screen
/// PIN). Behind an interface so the lock logic is testable.
abstract interface class BiometricGate {
  /// False when the device has no biometrics AND no screen lock: the app
  /// lock is then skipped (it would be a lock without a key).
  Future<bool> isAvailable();

  /// Shows the system prompt. True only on success; false on cancel or any
  /// error (too many tries, no sensor, ...).
  Future<bool> authenticate(String reason);
}
