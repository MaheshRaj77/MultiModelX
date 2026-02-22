import 'dart:convert';
import 'package:http/http.dart' as http;

/// Central translation engine using MyMemory API.
/// Future-ready for LibreTranslate swap.
class TranslatorService {
  static const String _myMemoryBaseUrl =
      'https://api.mymemory.translated.net/get';

  /// Translate [text] from [sourceLang] to [targetLang].
  /// Language codes should be ISO 639-1 (e.g. 'en', 'hi', 'es').
  Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    // FR-S5: Validate empty input
    if (text.trim().isEmpty) {
      return '';
    }

    // FR-S1: HTTP GET request
    final uri = Uri.parse(_myMemoryBaseUrl).replace(queryParameters: {
      'q': text,
      'langpair': '$sourceLang|$targetLang',
    });

    try {
      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Translation request timed out'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final translatedText =
            data['responseData']['translatedText'] as String? ?? '';
        return translatedText;
      } else {
        throw Exception('Translation API returned ${response.statusCode}');
      }
    } catch (e) {
      // FR-S4: Handle API errors gracefully
      throw TranslationException('Translation failed: ${e.toString()}');
    }
  }
}

class TranslationException implements Exception {
  final String message;
  TranslationException(this.message);

  @override
  String toString() => message;
}
