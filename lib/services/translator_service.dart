import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:translator/translator.dart' as translator;

/// Production-grade translation engine:
/// - OpenRouter primary path with retries and model fallback
/// - Optional Google Translate fallback for resilience
/// - Chunking for long input and placeholder protection for consistency
class TranslatorService {
  static const String _defaultOpenRouterBaseUrl =
      'https://openrouter.ai/api/v1/chat/completions';
  static const String _defaultApiKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
    defaultValue: '',
  );
  static const String _appTitle = String.fromEnvironment(
    'OPENROUTER_APP_TITLE',
    defaultValue: 'MultiModel X',
  );
  static const String _appReferrer = String.fromEnvironment(
    'OPENROUTER_APP_REFERRER',
    defaultValue: 'https://multimodelx.local',
  );

  static const List<String> _models = [
    'google/gemini-2.0-flash-001',
    'anthropic/claude-3.5-haiku',
    'openai/gpt-4o-mini',
  ];

  static const int maxInputLength = 5000;
  static const int _maxRetries = 3;
  static const int _chunkSoftLimit = 1200;
  static const int _cacheSize = 150;

  static const Map<String, String> _languageNames = {
    'ar': 'Arabic',
    'bn': 'Bengali',
    'de': 'German',
    'en': 'English',
    'es': 'Spanish',
    'fr': 'French',
    'gu': 'Gujarati',
    'hi': 'Hindi',
    'it': 'Italian',
    'ja': 'Japanese',
    'kn': 'Kannada',
    'ko': 'Korean',
    'ml': 'Malayalam',
    'mr': 'Marathi',
    'pa': 'Punjabi',
    'pt': 'Portuguese',
    'ru': 'Russian',
    'ta': 'Tamil',
    'te': 'Telugu',
    'ur': 'Urdu',
    'zh': 'Chinese',
  };

  final http.Client _client;
  final translator.GoogleTranslator _fallbackTranslator;
  final String _apiKey;
  final String _baseUrl;
  final bool _enableFallback;
  final LinkedHashMap<String, String> _cache = LinkedHashMap<String, String>();

  TranslatorService({
    http.Client? client,
    translator.GoogleTranslator? fallbackTranslator,
    String? apiKey,
    String? baseUrl,
    bool enableFallback = true,
  }) : _client = client ?? http.Client(),
       _fallbackTranslator =
           fallbackTranslator ?? translator.GoogleTranslator(),
       _apiKey = (apiKey ?? _defaultApiKey).trim(),
       _baseUrl = (baseUrl ?? _defaultOpenRouterBaseUrl).trim(),
       _enableFallback = enableFallback;

  /// Translate [text] from [sourceLang] to [targetLang].
  /// Language codes should be ISO 639-1 (for example: en, hi, es).
  Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    if (text.trim().isEmpty) {
      return '';
    }

    final normalizedSourceLang = sourceLang.trim().toLowerCase();
    final normalizedTargetLang = targetLang.trim().toLowerCase();

    if (normalizedSourceLang == normalizedTargetLang) {
      return text;
    }

    if (text.length > maxInputLength) {
      throw TranslationException(
        'Text exceeds maximum of $maxInputLength characters. '
        'Current: ${text.length}',
      );
    }

    final cacheKey = '$normalizedSourceLang|$normalizedTargetLang|$text';
    final cached = _cache[cacheKey];
    if (cached != null) {
      return cached;
    }

    final chunks = _splitIntoChunks(text);
    final translatedChunks = <String>[];

    for (final chunk in chunks) {
      if (chunk.isEmpty) {
        translatedChunks.add(chunk);
        continue;
      }

      final maskedChunk = _maskProtectedTokens(chunk);
      final translatedMaskedChunk = await _translateChunk(
        text: maskedChunk.maskedText,
        sourceLang: normalizedSourceLang,
        targetLang: normalizedTargetLang,
      );
      translatedChunks.add(
        _restoreProtectedTokens(
          text: translatedMaskedChunk,
          tokenMap: maskedChunk.tokenMap,
        ),
      );
    }

    final translated = translatedChunks.join();
    if (translated.trim().isEmpty) {
      throw TranslationException('Received empty translation output.');
    }

    _putCache(cacheKey, translated);
    return translated;
  }

  Future<String> _translateChunk({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    Exception? lastException;

    if (_apiKey.isNotEmpty) {
      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        if (attempt > 0) {
          final delayMs = 400 * (1 << attempt) + Random().nextInt(200);
          await Future.delayed(Duration(milliseconds: delayMs));
        }

        final model = _models[attempt % _models.length];
        final sourceLabel = _languageLabel(sourceLang);
        final targetLabel = _languageLabel(targetLang);

        try {
          final translated = await _translateWithOpenRouter(
            text: text,
            model: model,
            sourceLabel: sourceLabel,
            targetLabel: targetLabel,
          );
          if (translated.trim().isNotEmpty) {
            return translated;
          }
        } catch (e) {
          if (e is TranslationException) {
            rethrow;
          }
          lastException = e is Exception ? e : Exception(e.toString());
        }
      }
    }

    if (_enableFallback) {
      try {
        return await _translateWithFallback(
          text: text,
          sourceLang: sourceLang,
          targetLang: targetLang,
        );
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());
      }
    }

    if (_apiKey.isEmpty) {
      throw TranslationException(
        'Translation service is not configured. Set OPENROUTER_API_KEY '
        'or enable fallback translation.',
      );
    }

    throw TranslationException(
      'Translation failed after $_maxRetries attempts: '
      '${lastException?.toString() ?? "Unknown error"}',
    );
  }

  Future<String> _translateWithOpenRouter({
    required String text,
    required String model,
    required String sourceLabel,
    required String targetLabel,
  }) async {
    final response = await _client
        .post(
          Uri.parse(_baseUrl),
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
            'HTTP-Referer': _appReferrer,
            'X-Title': _appTitle,
          },
          body: json.encode({
            'model': model,
            'temperature': 0,
            'top_p': 1,
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are a professional translator. Translate from '
                    '$sourceLabel to $targetLabel.\n'
                    'Output requirements:\n'
                    '- Return only translated text.\n'
                    '- Preserve line breaks, whitespace, punctuation, lists, and formatting.\n'
                    '- Preserve URLs, emails, code spans, placeholders like [[KEEP_0]].\n'
                    '- Keep names, numbers, and units accurate.\n'
                    '- Do not add commentary or quotation marks.',
              },
              {'role': 'user', 'content': text},
            ],
          }),
        )
        .timeout(
          const Duration(seconds: 18),
          onTimeout: () => throw Exception('Translation request timed out.'),
        );

    if (response.statusCode == 401) {
      throw TranslationException(
        'Unauthorized: invalid OPENROUTER_API_KEY configuration.',
      );
    }

    if (response.statusCode == 429) {
      throw Exception('Rate limited or quota exceeded for model $model.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Translation API returned ${response.statusCode}.');
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    final error = data['error'];
    if (error is Map<String, dynamic>) {
      throw Exception('API Error: ${error['message'] ?? 'Unknown error'}');
    }

    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      throw Exception('Unexpected API response format: choices missing.');
    }

    final message = choices.first['message'];
    if (message is! Map<String, dynamic>) {
      throw Exception('Unexpected API response format: message missing.');
    }

    final content = message['content'];
    String translatedText;
    if (content is String) {
      translatedText = content;
    } else if (content is List && content.isNotEmpty) {
      final buffer = StringBuffer();
      for (final part in content) {
        if (part is Map<String, dynamic> && part['type'] == 'text') {
          buffer.write(part['text'] ?? '');
        }
      }
      translatedText = buffer.toString();
    } else {
      translatedText = '';
    }

    final cleaned = _cleanTranslatedText(translatedText);
    if (cleaned.isEmpty) {
      throw Exception('Received empty translation text from API.');
    }

    return cleaned;
  }

  Future<String> _translateWithFallback({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    final translated = await _fallbackTranslator.translate(
      text,
      from: sourceLang,
      to: targetLang,
    );
    final cleaned = _cleanTranslatedText(translated.text);
    if (cleaned.isEmpty) {
      throw Exception('Fallback translation returned empty output.');
    }
    return cleaned;
  }

  List<String> _splitIntoChunks(String text) {
    if (text.length <= _chunkSoftLimit) {
      return <String>[text];
    }

    final lines = text.split('\n');
    final chunks = <String>[];
    final buffer = <String>[];
    var currentLength = 0;

    for (final line in lines) {
      final lineLength = line.length;
      final projectedLength =
          currentLength + lineLength + (buffer.isEmpty ? 0 : 1);

      if (buffer.isNotEmpty && projectedLength > _chunkSoftLimit) {
        chunks.add(buffer.join('\n'));
        buffer.clear();
        currentLength = 0;
      }

      if (lineLength > _chunkSoftLimit) {
        var cursor = 0;
        while (cursor < line.length) {
          final end = min(cursor + _chunkSoftLimit, line.length);
          chunks.add(line.substring(cursor, end));
          cursor = end;
        }
        continue;
      }

      buffer.add(line);
      currentLength += lineLength + (buffer.length > 1 ? 1 : 0);
    }

    if (buffer.isNotEmpty) {
      chunks.add(buffer.join('\n'));
    }

    return chunks;
  }

  _MaskedText _maskProtectedTokens(String text) {
    final tokenPattern = RegExp(
      r'(https?:\/\/\S+|www\.\S+|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}|`[^`]+`|\{\{[^{}]+\}\}|\$\{[^{}]+\}|%[sd])',
    );

    var index = 0;
    final tokenMap = <String, String>{};

    final maskedText = text.replaceAllMapped(tokenPattern, (match) {
      final token = '[[KEEP_$index]]';
      tokenMap[token] = match.group(0) ?? '';
      index++;
      return token;
    });

    return _MaskedText(maskedText: maskedText, tokenMap: tokenMap);
  }

  String _restoreProtectedTokens({
    required String text,
    required Map<String, String> tokenMap,
  }) {
    var restored = text;
    tokenMap.forEach((token, value) {
      restored = restored.replaceAll(token, value);
    });
    return restored;
  }

  void _putCache(String key, String value) {
    _cache[key] = value;
    if (_cache.length > _cacheSize) {
      _cache.remove(_cache.keys.first);
    }
  }

  void dispose() {
    _client.close();
  }

  String _languageLabel(String code) {
    final name = _languageNames[code];
    if (name != null) {
      return '$name ($code)';
    }
    return code.toUpperCase();
  }

  String _cleanTranslatedText(String text) {
    var cleaned = text.trim();

    cleaned = cleaned.replaceAll(RegExp(r'^```[a-zA-Z]*\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s*```$'), '');
    cleaned = cleaned.replaceFirst(
      RegExp(r'^(translation|translated text)\s*:\s*', caseSensitive: false),
      '',
    );

    if (cleaned.length >= 2 &&
        ((cleaned.startsWith('"') && cleaned.endsWith('"')) ||
            (cleaned.startsWith('\'') && cleaned.endsWith('\'')))) {
      cleaned = cleaned.substring(1, cleaned.length - 1).trim();
    }

    return cleaned;
  }
}

class _MaskedText {
  final String maskedText;
  final Map<String, String> tokenMap;

  const _MaskedText({required this.maskedText, required this.tokenMap});
}

class TranslationException implements Exception {
  final String message;
  TranslationException(this.message);

  @override
  String toString() => message;
}
