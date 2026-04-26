import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:multimodal_translator/services/translator_service.dart';
import 'package:multimodal_translator/services/app_config.dart';

void main() {
  group('TranslatorService', () {
    test(
      'returns translated text on 200 OK with explicit language labels',
      () async {
        late Map<String, dynamic> payload;

        final mockClient = MockClient((request) async {
          payload = json.decode(request.body) as Map<String, dynamic>;
          return http.Response(
            json.encode({
              'choices': [
                {
                  'message': {'content': 'Hola'},
                },
              ],
            }),
            200,
          );
        });

        final service = TranslatorService(
          client: mockClient,
          apiKey: 'test-api-key',
          enableFallback: false,
        );
        final result = await service.translate(
          text: 'Hello',
          sourceLang: 'en',
          targetLang: 'es',
        );

        expect(result, 'Hola');
        expect(payload['temperature'], 0);
        expect(payload['top_p'], 1);

        final messages = payload['messages'] as List<dynamic>;
        final systemMessage =
            messages.firstWhere((m) => m['role'] == 'system')
                as Map<String, dynamic>;
        final systemPrompt = systemMessage['content'] as String;
        expect(systemPrompt, contains('English (en)'));
        expect(systemPrompt, contains('Spanish (es)'));
      },
    );

    test('uses proxy mode when a translation proxy is configured', () async {
      late Uri requestedUri;

      final mockClient = MockClient((request) async {
        requestedUri = request.url;
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          json.encode({
            'choices': [
              {
                'message': {'content': 'Hola'},
              },
            ],
          }),
          200,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        appConfig: const AppConfig(
          openRouterApiKey: '',
          translationBaseUrl: AppConfig.defaultTranslationBaseUrl,
          translationProxyUrl: 'https://proxy.example/api/v1/chat/completions',
          appTitle: 'MultiModel X',
          appReferrer: 'https://example.com',
          enableFallbackTranslation: false,
        ),
        enableFallback: false,
      );

      final result = await service.translate(
        text: 'Hello',
        sourceLang: 'en',
        targetLang: 'es',
      );

      expect(result, 'Hola');
      expect(
        requestedUri.toString(),
        'https://proxy.example/api/v1/chat/completions',
      );
    });

    test('returns empty string for empty input', () async {
      final service = TranslatorService();
      final result = await service.translate(
        text: '   ',
        sourceLang: 'en',
        targetLang: 'es',
      );
      expect(result, '');
    });

    test(
      'throws TranslationException for input exceeding max length',
      () async {
        final service = TranslatorService();
        final longText = 'a' * (TranslatorService.maxInputLength + 1);
        expect(
          () => service.translate(
            text: longText,
            sourceLang: 'en',
            targetLang: 'es',
          ),
          throwsA(isA<TranslationException>()),
        );
      },
    );

    test(
      'throws TranslationException on quota exceeded (429 status)',
      () async {
        final mockClient = MockClient((request) async {
          return http.Response(
            json.encode({
              'error': {'message': 'Quota exceeded'},
            }),
            429,
          );
        });

        final service = TranslatorService(
          client: mockClient,
          apiKey: 'test-api-key',
          enableFallback: false,
        );
        expect(
          () => service.translate(
            text: 'Hello',
            sourceLang: 'en',
            targetLang: 'es',
          ),
          throwsA(
            isA<TranslationException>().having(
              (e) => e.message,
              'message',
              contains('quota'),
            ),
          ),
        );
      },
    );

    test('throws TranslationException on Unauthorized (401 status)', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          json.encode({
            'error': {'message': 'Unauthorized'},
          }),
          401,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );
      expect(
        () => service.translate(
          text: 'Hello',
          sourceLang: 'en',
          targetLang: 'es',
        ),
        throwsA(
          isA<TranslationException>().having(
            (e) => e.message,
            'message',
            contains('Unauthorized'),
          ),
        ),
      );
    });

    test(
      'returns original text when source and target language are same',
      () async {
        var callCount = 0;
        final mockClient = MockClient((request) async {
          callCount++;
          return http.Response('Server Error', 500);
        });

        final service = TranslatorService(
          client: mockClient,
          apiKey: 'test-api-key',
          enableFallback: false,
        );
        final result = await service.translate(
          text: 'No translation needed',
          sourceLang: 'en',
          targetLang: 'en',
        );

        expect(result, 'No translation needed');
        expect(callCount, 0);
      },
    );

    test(
      'cleans wrapped translation labels and quotes from model output',
      () async {
        final mockClient = MockClient((request) async {
          return http.Response(
            json.encode({
              'choices': [
                {
                  'message': {'content': 'Translation: "Hola"'},
                },
              ],
            }),
            200,
          );
        });

        final service = TranslatorService(
          client: mockClient,
          apiKey: 'test-api-key',
          enableFallback: false,
        );
        final result = await service.translate(
          text: 'Hello',
          sourceLang: 'en',
          targetLang: 'es',
        );

        expect(result, 'Hola');
      },
    );

    test('retries on transient failure then succeeds', () async {
      int callCount = 0;
      final mockClient = MockClient((request) async {
        callCount++;
        if (callCount < 3) {
          return http.Response('Server Error', 500);
        }
        return http.Response(
          json.encode({
            'choices': [
              {
                'message': {'content': 'Bonjour'},
              },
            ],
          }),
          200,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );
      final result = await service.translate(
        text: 'Hello',
        sourceLang: 'en',
        targetLang: 'fr',
      );
      expect(result, 'Bonjour');
      expect(callCount, 3);
    });

    test('retries when model returns untranslated output', () async {
      int callCount = 0;
      final mockClient = MockClient((request) async {
        callCount++;
        if (callCount == 1) {
          return http.Response(
            json.encode({
              'choices': [
                {
                  'message': {'content': 'Hello world'},
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          '{"choices":[{"message":{"content":"\\u0928\\u092e\\u0938\\u094d\\u0924\\u0947 \\u0926\\u0941\\u0928\\u093f\\u092f\\u093e"}}]}',
          200,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );
      final result = await service.translate(
        text: 'Hello world',
        sourceLang: 'en',
        targetLang: 'hi',
      );

      expect(result, 'नमस्ते दुनिया');
      expect(callCount, 2);
    });

    test('auto-detects source when selected source script mismatches input', () async {
      late Map<String, dynamic> payload;

      final mockClient = MockClient((request) async {
        payload = json.decode(request.body) as Map<String, dynamic>;
        return http.Response(
          '{"choices":[{"message":{"content":"\\u0928\\u092e\\u0938\\u094d\\u0924\\u0947"}}]}',
          200,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );

      final result = await service.translate(
        text: 'hello',
        sourceLang: 'ta',
        targetLang: 'hi',
      );

      expect(result, 'नमस्ते');

      final messages = payload['messages'] as List<dynamic>;
      final systemMessage =
          messages.firstWhere((m) => m['role'] == 'system')
              as Map<String, dynamic>;
      final systemPrompt = systemMessage['content'] as String;
      expect(systemPrompt, contains('Auto-detect (user selected Tamil (ta))'));
      expect(systemPrompt, contains('Hindi (hi)'));
    });

    test('keeps selected source when input script matches source language', () async {
      late Map<String, dynamic> payload;

      final mockClient = MockClient((request) async {
        payload = json.decode(request.body) as Map<String, dynamic>;
        return http.Response(
          '{"choices":[{"message":{"content":"\\u0928\\u092e\\u0938\\u094d\\u0924\\u0947"}}]}',
          200,
        );
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );

      final result = await service.translate(
        text: 'வணக்கம்',
        sourceLang: 'ta',
        targetLang: 'hi',
      );

      expect(result, 'नमस्ते');

      final messages = payload['messages'] as List<dynamic>;
      final systemMessage =
          messages.firstWhere((m) => m['role'] == 'system')
              as Map<String, dynamic>;
      final systemPrompt = systemMessage['content'] as String;
      expect(systemPrompt, contains('Tamil (ta)'));
      expect(systemPrompt, isNot(contains('Auto-detect')));
    });

    test('throws after max retries on persistent failure', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Server Error', 500);
      });

      final service = TranslatorService(
        client: mockClient,
        apiKey: 'test-api-key',
        enableFallback: false,
      );
      expect(
        () => service.translate(
          text: 'Hello',
          sourceLang: 'en',
          targetLang: 'es',
        ),
        throwsA(
          isA<TranslationException>().having(
            (e) => e.message,
            'message',
            contains('3 attempts'),
          ),
        ),
      );
    });
  });
}
