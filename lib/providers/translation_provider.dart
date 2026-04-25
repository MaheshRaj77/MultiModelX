import 'package:flutter/foundation.dart';
import '../services/translator_service.dart';
import '../services/tts_service.dart';

/// Centralized translation + TTS provider.
/// Ensures single service instances shared across all screens.
class TranslationProvider extends ChangeNotifier {
  final TranslatorService translatorService;
  final TtsService ttsService;

  TranslationProvider({
    TranslatorService? translatorService,
    TtsService? ttsService,
  })  : translatorService = translatorService ?? TranslatorService(),
        ttsService = ttsService ?? TtsService();

  Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) {
    return translatorService.translate(
      text: text,
      sourceLang: sourceLang,
      targetLang: targetLang,
    );
  }

  Future<void> speak(String text, {String? languageCode, double? rate}) async {
    await ttsService.speak(text, languageCode: languageCode, rate: rate);
  }

  Future<void> stopSpeaking() => ttsService.stop();

  @override
  void dispose() {
    ttsService.dispose();
    super.dispose();
  }
}
