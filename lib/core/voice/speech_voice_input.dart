import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'voice_input.dart';

/// [VoiceInput] on the platform recognizer (`speech_to_text`), in Arabic.
class SpeechVoiceInput implements VoiceInput {
  final _speech = SpeechToText();
  bool? _ready;

  /// Egyptian Arabic first; the recognizer falls back to its default.
  static const locale = 'ar-EG';

  @override
  Future<bool> start({required void Function(String text, {required bool done}) onText}) async {
    try {
      _ready ??= await _speech.initialize();
      if (_ready != true) return false;
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (r) => onText(r.recognizedWords, done: r.finalResult),
      );
      return true;
    } catch (e) {
      debugPrint('voice: $e');
      return false;
    }
  }

  @override
  Future<void> stop() => _speech.stop();
}
