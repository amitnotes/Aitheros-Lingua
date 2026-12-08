import 'package:flutter_tts/flutter_tts.dart';

/// Result of a playback request. The UI must show the honest outcome.
enum PlaybackResult { played, unavailable }

/// Plays French text at normal or slow speed. Uses the device text-to-speech voice.
/// This is NOT validated reference audio, and the UI labels it that way.
abstract class FrenchAudio {
  Future<PlaybackResult> speak(String text, {required bool slow});
  Future<void> stop();
}

class DeviceFrenchAudio implements FrenchAudio {
  DeviceFrenchAudio([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;

  @override
  Future<PlaybackResult> speak(String text, {required bool slow}) async {
    try {
      if (!_configured) {
        await _tts.setLanguage('fr-FR');
        _configured = true;
      }
      await _tts.setSpeechRate(slow ? 0.3 : 0.5);
      final result = await _tts.speak(text);
      return result == 1 ? PlaybackResult.played : PlaybackResult.unavailable;
    } catch (_) {
      return PlaybackResult.unavailable;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
