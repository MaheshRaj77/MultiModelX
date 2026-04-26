import 'package:flutter_test/flutter_test.dart';
import 'package:multimodal_translator/services/app_config.dart';

void main() {
  test('prefers translation proxy when configured', () {
    const config = AppConfig(
      openRouterApiKey: 'secret',
      translationBaseUrl: AppConfig.defaultTranslationBaseUrl,
      translationProxyUrl: 'https://proxy.example/api/v1/chat/completions',
      appTitle: 'MultiModel X',
      appReferrer: 'https://example.com',
      enableFallbackTranslation: false,
    );

    expect(config.hasTranslationProxy, isTrue);
    expect(
      config.effectiveTranslationBaseUrl,
      'https://proxy.example/api/v1/chat/completions',
    );
    expect(config.enableFallbackTranslation, isFalse);
  });
}