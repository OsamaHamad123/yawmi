/// Speech to text for the one-line entry (+). An interface so the shell
/// stays plugin-free and tests can fake it; the device's own recognizer
/// does the work (free, no Claude involved).
abstract interface class VoiceInput {
  /// Asks for the mic permission the first time. False = not possible.
  Future<bool> start({required void Function(String text, {required bool done}) onText});

  Future<void> stop();
}
