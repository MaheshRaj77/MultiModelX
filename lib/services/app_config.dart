class AppConfig {
  static const String defaultTranslationBaseUrl =
      'https://openrouter.ai/api/v1/chat/completions';

  final String openRouterApiKey;
  final String translationBaseUrl;
  final String translationProxyUrl;
  final String appTitle;
  final String appReferrer;
  final bool enableFallbackTranslation;

  const AppConfig({
    required this.openRouterApiKey,
    required this.translationBaseUrl,
    required this.translationProxyUrl,
    required this.appTitle,
    required this.appReferrer,
    required this.enableFallbackTranslation,
  });

  factory AppConfig.fromEnvironment() {
    const openRouterApiKey = String.fromEnvironment(
      'OPENROUTER_API_KEY',
      defaultValue: '',
    );
    const translationBaseUrl = String.fromEnvironment(
      'OPENROUTER_BASE_URL',
      defaultValue: defaultTranslationBaseUrl,
    );
    const translationProxyUrl = String.fromEnvironment(
      'TRANSLATION_PROXY_URL',
      defaultValue: '',
    );
    const appTitle = String.fromEnvironment(
      'OPENROUTER_APP_TITLE',
      defaultValue: 'MultiModel X',
    );
    const appReferrer = String.fromEnvironment(
      'OPENROUTER_APP_REFERRER',
      defaultValue: 'https://multimodelx.local',
    );
    const enableFallbackTranslation = bool.fromEnvironment(
      'ENABLE_FALLBACK_TRANSLATION',
      defaultValue: true,
    );

    return AppConfig(
      openRouterApiKey: openRouterApiKey.trim(),
      translationBaseUrl: translationBaseUrl.trim(),
      translationProxyUrl: translationProxyUrl.trim(),
      appTitle: appTitle.trim(),
      appReferrer: appReferrer.trim(),
      enableFallbackTranslation: enableFallbackTranslation,
    );
  }

  static final AppConfig current = AppConfig.fromEnvironment();

  bool get hasTranslationProxy => translationProxyUrl.isNotEmpty;

  String get effectiveTranslationBaseUrl =>
      hasTranslationProxy ? translationProxyUrl : translationBaseUrl;
}