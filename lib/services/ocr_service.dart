import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/language.dart';

/// OCR service using Google ML Kit's on-device text recognition.
class OcrService {
  static const List<Language> supportedSourceLanguages = <Language>[
    Language(code: 'en', name: 'English', nativeName: 'English'),
    Language(code: 'es', name: 'Spanish', nativeName: 'Español'),
    Language(code: 'fr', name: 'French', nativeName: 'Français'),
    Language(code: 'de', name: 'German', nativeName: 'Deutsch'),
    Language(code: 'it', name: 'Italian', nativeName: 'Italiano'),
    Language(code: 'pt', name: 'Portuguese', nativeName: 'Português'),
    Language(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी'),
    Language(code: 'mr', name: 'Marathi', nativeName: 'मराठी'),
    Language(code: 'zh', name: 'Chinese', nativeName: '中文'),
    Language(code: 'ja', name: 'Japanese', nativeName: '日本語'),
    Language(code: 'ko', name: 'Korean', nativeName: '한국어'),
  ];

  static const Set<String> _supportedSourceLanguageCodes = <String>{
    'en',
    'es',
    'fr',
    'de',
    'it',
    'pt',
    'hi',
    'mr',
    'zh',
    'ja',
    'ko',
  };

  static const Set<String> _devanagariLanguageCodes = <String>{'hi', 'mr'};

  /// Extract text from an image file.
  Future<String> extractTextFromImage(
    File imageFile, {
    String? sourceLanguageCode,
  }) async {
    final inputImage = InputImage.fromFile(imageFile);
    final scripts = _scriptsToTry(sourceLanguageCode);

    var bestText = '';
    for (final script in scripts) {
      final recognizer = TextRecognizer(script: script);
      try {
        final recognizedText = await recognizer.processImage(inputImage);
        if (recognizedText.text.trim().length > bestText.trim().length) {
          bestText = recognizedText.text;
        }
      } finally {
        await recognizer.close();
      }

      // Early exit when OCR already produced substantial text.
      if (bestText.trim().length >= 40) {
        break;
      }
    }

    return bestText;
  }

  /// Extract text from image at the given path.
  Future<String> extractTextFromPath(
    String imagePath, {
    String? sourceLanguageCode,
  }) async {
    return extractTextFromImage(
      File(imagePath),
      sourceLanguageCode: sourceLanguageCode,
    );
  }

  static bool isSupportedSourceLanguage(String languageCode) {
    return _supportedSourceLanguageCodes.contains(languageCode.toLowerCase());
  }

  static TextRecognitionScript scriptForLanguageCode(
    String? languageCode,
  ) {
    final normalizedCode = (languageCode ?? 'en').toLowerCase();

    if (_devanagariLanguageCodes.contains(normalizedCode)) {
      return TextRecognitionScript.devanagiri;
    }

    switch (normalizedCode) {
      case 'zh':
        return TextRecognitionScript.chinese;
      case 'ja':
        return TextRecognitionScript.japanese;
      case 'ko':
        return TextRecognitionScript.korean;
      default:
        return TextRecognitionScript.latin;
    }
  }

  static List<TextRecognitionScript> _scriptsToTry(String? languageCode) {
    final preferred = scriptForLanguageCode(languageCode);
    final candidates = <TextRecognitionScript>[
      preferred,
      TextRecognitionScript.latin,
      TextRecognitionScript.devanagiri,
      TextRecognitionScript.japanese,
      TextRecognitionScript.chinese,
      TextRecognitionScript.korean,
    ];

    final unique = <TextRecognitionScript>[];
    for (final script in candidates) {
      if (!unique.contains(script)) {
        unique.add(script);
      }
    }
    return unique;
  }

  void dispose() {
    // Recognizers are created per call so there is nothing to dispose here.
  }
}
