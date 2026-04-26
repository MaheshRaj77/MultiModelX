import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:translator/translator.dart' as translator;

import 'app_config.dart';

/// Production-grade translation engine:
/// - OpenRouter primary path with retries and model fallback
/// - Optional Google Translate fallback for resilience
/// - Chunking for long input and placeholder protection for consistency
class TranslatorService {
  static const List<String> _models = [
    'openai/gpt-4o-mini',
    'google/gemini-2.0-flash-001',
    'anthropic/claude-3.5-haiku',
  ];

  static const int maxInputLength = 5000;
  static const int _maxRetries = 3;
  static const int _chunkSoftLimit = 1200;
  static const int _cacheSize = 150;

  static const Map<String, String> _targetScriptHints = {
    'ar': r'[\u0600-\u06FF]',
    'bn': r'[\u0980-\u09FF]',
    'gu': r'[\u0A80-\u0AFF]',
    'hi': r'[\u0900-\u097F]',
    'ja': r'[\u3040-\u30FF\u4E00-\u9FFF]',
    'kn': r'[\u0C80-\u0CFF]',
    'ko': r'[\uAC00-\uD7AF]',
    'ml': r'[\u0D00-\u0D7F]',
    'mr': r'[\u0900-\u097F]',
    'pa': r'[\u0A00-\u0A7F]',
    'ru': r'[\u0400-\u04FF]',
    'ta': r'[\u0B80-\u0BFF]',
    'te': r'[\u0C00-\u0C7F]',
    'ur': r'[\u0600-\u06FF]',
    'zh': r'[\u4E00-\u9FFF]',
  };

  static const Map<String, String> _sourceScriptHints = {
    'ar': r'[\u0600-\u06FF]',
    'bn': r'[\u0980-\u09FF]',
    'de': r'[A-Za-z\u00C0-\u024F]',
    'en': r'[A-Za-z]',
    'es': r'[A-Za-z\u00C0-\u024F]',
    'fr': r'[A-Za-z\u00C0-\u024F]',
    'gu': r'[\u0A80-\u0AFF]',
    'hi': r'[\u0900-\u097F]',
    'it': r'[A-Za-z\u00C0-\u024F]',
    'ja': r'[\u3040-\u30FF\u4E00-\u9FFF]',
    'kn': r'[\u0C80-\u0CFF]',
    'ko': r'[\uAC00-\uD7AF]',
    'ml': r'[\u0D00-\u0D7F]',
    'mr': r'[\u0900-\u097F]',
    'pa': r'[\u0A00-\u0A7F]',
    'pt': r'[A-Za-z\u00C0-\u024F]',
    'ru': r'[\u0400-\u04FF]',
    'ta': r'[\u0B80-\u0BFF]',
    'te': r'[\u0C00-\u0C7F]',
    'ur': r'[\u0600-\u06FF]',
    'zh': r'[\u4E00-\u9FFF]',
  };

  static final RegExp _globalLetterPattern = RegExp(
    r'[A-Za-z\u00C0-\u024F\u0400-\u04FF\u0600-\u06FF\u0900-\u097F\u0980-\u09FF\u0A00-\u0A7F\u0A80-\u0AFF\u0B80-\u0BFF\u0C00-\u0C7F\u0C80-\u0CFF\u0D00-\u0D7F\u3040-\u30FF\u4E00-\u9FFF\uAC00-\uD7AF]',
  );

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
  final AppConfig _config;
  final String _apiKey;
  final String _baseUrl;
  final bool _enableFallback;
  final bool _attemptPrimaryTranslation;
  final LinkedHashMap<String, String> _cache = LinkedHashMap<String, String>();

  TranslatorService({
    http.Client? client,
    translator.GoogleTranslator? fallbackTranslator,
    String? apiKey,
    String? baseUrl,
    bool enableFallback = true,
    AppConfig? appConfig,
  }) : _client = client ?? http.Client(),
       _fallbackTranslator =
           fallbackTranslator ?? translator.GoogleTranslator(),
       _config = appConfig ?? AppConfig.current,
       _apiKey = _resolveApiKey(apiKey, appConfig),
       _baseUrl = _resolveBaseUrl(baseUrl, appConfig),
       _enableFallback = _resolveEffectiveEnableFallback(
         enableFallback,
         apiKey,
         baseUrl,
         appConfig,
       ),
       _attemptPrimaryTranslation =
           _resolveAttemptPrimaryTranslation(apiKey, baseUrl, appConfig);

  static String _resolveApiKey(String? apiKey, AppConfig? appConfig) {
    final config = appConfig ?? AppConfig.current;
    return (apiKey ?? config.openRouterApiKey).trim();
  }

  static String _resolveBaseUrl(String? baseUrl, AppConfig? appConfig) {
    final config = appConfig ?? AppConfig.current;
    return (baseUrl ?? config.effectiveTranslationBaseUrl).trim();
  }

  static bool _resolveEnableFallback(AppConfig? appConfig) {
    final config = appConfig ?? AppConfig.current;
    return config.enableFallbackTranslation;
  }

  static bool _resolveEffectiveEnableFallback(
    bool enableFallback,
    String? apiKey,
    String? baseUrl,
    AppConfig? appConfig,
  ) {
    if (!enableFallback) {
      return false;
    }

    if (_resolveEnableFallback(appConfig)) {
      return true;
    }

    // If no primary backend is configured, automatically allow fallback so
    // translation remains usable instead of failing with a config dead-end.
    return !_resolveAttemptPrimaryTranslation(apiKey, baseUrl, appConfig);
  }

  static bool _resolveAttemptPrimaryTranslation(
    String? apiKey,
    String? baseUrl,
    AppConfig? appConfig,
  ) {
    final config = appConfig ?? AppConfig.current;
    final resolvedApiKey = (apiKey ?? config.openRouterApiKey).trim();
    final resolvedBaseUrl =
        (baseUrl ?? config.effectiveTranslationBaseUrl).trim();

    if (resolvedBaseUrl.isEmpty) {
      return false;
    }

    if (config.hasTranslationProxy) {
      return true;
    }

    if (resolvedApiKey.isNotEmpty) {
      return true;
    }

    return resolvedBaseUrl != AppConfig.defaultTranslationBaseUrl;
  }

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
    final effectiveSourceLang = _resolveEffectiveSourceLanguage(
      selectedSourceLang: normalizedSourceLang,
      text: text,
    );

    if (effectiveSourceLang == normalizedTargetLang) {
      return text;
    }

    if (text.length > maxInputLength) {
      throw TranslationException(
        'Text exceeds maximum of $maxInputLength characters. '
        'Current: ${text.length}',
      );
    }

    final cacheKey = '$effectiveSourceLang|$normalizedTargetLang|$text';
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
        sourceLang: effectiveSourceLang,
        targetLang: normalizedTargetLang,
        selectedSourceLang: normalizedSourceLang,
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
    required String selectedSourceLang,
  }) async {
    Exception? lastException;

    if (_attemptPrimaryTranslation) {
      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        if (attempt > 0) {
          final delayMs = 400 * (1 << attempt) + Random().nextInt(200);
          await Future.delayed(Duration(milliseconds: delayMs));
        }

        final model = _models[attempt % _models.length];
        final sourceLabel = _sourceLanguageLabel(
          effectiveCode: sourceLang,
          selectedCode: selectedSourceLang,
        );
        final targetLabel = _languageLabel(targetLang);

        try {
          final translated = await _translateWithOpenRouter(
            text: text,
            model: model,
            sourceLabel: sourceLabel,
            targetLabel: targetLabel,
          );
          if (translated.trim().isNotEmpty &&
              !_isLikelyLowQualityTranslation(
                sourceText: text,
                translatedText: translated,
                targetLang: targetLang,
              )) {
            return translated;
          }
          lastException = Exception('Low quality output from model $model.');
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
        final fallback = await _translateWithFallback(
          text: text,
          sourceLang: sourceLang,
          targetLang: targetLang,
        );
        if (_isLikelyLowQualityTranslation(
          sourceText: text,
          translatedText: fallback,
          targetLang: targetLang,
        )) {
          throw Exception('Fallback output failed quality checks.');
        }
        return fallback;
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
            if (_apiKey.isNotEmpty) 'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
            'HTTP-Referer': _config.appReferrer,
            'X-Title': _config.appTitle,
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
                    '- Preserve the original meaning, tone, and intent naturally in $targetLabel.\n'
                    '- Prefer fluent, idiomatic translation over literal word-by-word translation.\n'
                    '- Return only translated text.\n'
                    '- Preserve line breaks, whitespace, punctuation, lists, and formatting.\n'
                    '- Preserve URLs, emails, code spans, placeholders like [[KEEP_0]].\n'
                    '- Keep names, numbers, and units accurate.\n'
                    '- Do not transliterate the full sentence into Latin script when the target language uses another script.\n'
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

  String _sourceLanguageLabel({
    required String effectiveCode,
    required String selectedCode,
  }) {
    if (effectiveCode == 'auto') {
      return 'Auto-detect (user selected ${_languageLabel(selectedCode)})';
    }
    return _languageLabel(effectiveCode);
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

  bool _isLikelyLowQualityTranslation({
    required String sourceText,
    required String translatedText,
    required String targetLang,
  }) {
    final sourceNormalized = _normalizeForComparison(sourceText);
    final translatedNormalized = _normalizeForComparison(translatedText);

    if (translatedNormalized.isEmpty) {
      return true;
    }

    if (sourceNormalized == translatedNormalized) {
      return true;
    }

    if (_isWrongScriptForTarget(translatedText, targetLang)) {
      return true;
    }

    return false;
  }

  String _normalizeForComparison(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), '')
        .trim();
  }

  bool _isWrongScriptForTarget(String translatedText, String targetLang) {
    final hintPattern = _targetScriptHints[targetLang];
    if (hintPattern == null) {
      return false;
    }

    final allLetters = _globalLetterPattern.allMatches(translatedText).length;
    if (allLetters == 0) {
      return false;
    }

    final targetLetters = RegExp(hintPattern).allMatches(translatedText).length;
    final ratio = targetLetters / allLetters;
    return ratio < 0.25;
  }

  String _resolveEffectiveSourceLanguage({
    required String selectedSourceLang,
    required String text,
  }) {
    final hintPattern = _sourceScriptHints[selectedSourceLang];
    if (hintPattern == null) {
      return selectedSourceLang;
    }

    final allLetters = _globalLetterPattern.allMatches(text).length;
    if (allLetters == 0) {
      return selectedSourceLang;
    }

    final sourceLetters = RegExp(hintPattern).allMatches(text).length;
    final ratio = sourceLetters / allLetters;

    if (ratio >= 0.25) {
      return selectedSourceLang;
    }

    return 'auto';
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
