import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-Speech service for voice playback of translated text.
class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> _init() async {
    if (_isInitialized) return;
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setPitch(1.0);
    _isInitialized = true;
  }

  Future<void> speak(
    String text, {
    String? languageCode,
    double? rate,
    double? pitch,
  }) async {
    await _init();
    if (rate != null) await _flutterTts.setSpeechRate(rate);
    if (pitch != null) await _flutterTts.setPitch(pitch);
    if (languageCode != null) {
      await _flutterTts.setLanguage(languageCode);
    }
    await _flutterTts.speak(text);
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  void dispose() {
    _flutterTts.stop();
  }
}
