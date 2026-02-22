import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// OCR service using Google ML Kit's on-device text recognition.
class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Extract text from an image file.
  Future<String> extractTextFromImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);
    return recognizedText.text;
  }

  /// Extract text from image at the given path.
  Future<String> extractTextFromPath(String imagePath) async {
    return extractTextFromImage(File(imagePath));
  }

  void dispose() {
    _textRecognizer.close();
  }
}
