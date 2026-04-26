import 'package:flutter_test/flutter_test.dart';
import 'package:multimodal_translator/services/ocr_service.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() {
  group('OcrService', () {
    test('maps language codes to ML Kit scripts', () {
      expect(
        OcrService.scriptForLanguageCode('en'),
        TextRecognitionScript.latin,
      );
      expect(
        OcrService.scriptForLanguageCode('hi'),
        TextRecognitionScript.devanagiri,
      );
      expect(
        OcrService.scriptForLanguageCode('zh'),
        TextRecognitionScript.chinese,
      );
      expect(
        OcrService.scriptForLanguageCode('ja'),
        TextRecognitionScript.japanese,
      );
      expect(
        OcrService.scriptForLanguageCode('ko'),
        TextRecognitionScript.korean,
      );
    });

    test('exposes only ML Kit OCR source languages', () {
      expect(OcrService.isSupportedSourceLanguage('en'), isTrue);
      expect(OcrService.isSupportedSourceLanguage('hi'), isTrue);
      expect(OcrService.isSupportedSourceLanguage('ta'), isFalse);
      expect(OcrService.isSupportedSourceLanguage('ru'), isFalse);
    });
  });
}