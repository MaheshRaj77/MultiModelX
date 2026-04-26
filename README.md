# MultiModel X

MultiModel X is a Flutter app for text, image, audio, and video translation. The app now uses a provider-backed translation layer, script-aware OCR, and a production-oriented runtime configuration model.

## What Changed

- Translation is centralized in `lib/services/translator_service.dart` and shared through providers.
- Runtime translation settings live in `lib/services/app_config.dart`.
- Image and video OCR use Google ML Kit with script-aware recognition.
- OCR source languages are narrowed to the scripts ML Kit can actually read.
- Audio input now uses resolved speech locales and explicit permission handling.
- History updates are written from the completed translation result, not from stale state.

## Requirements

- Flutter stable
- Android Studio or Xcode as needed for mobile builds
- CocoaPods on macOS for iOS builds

## Installation

```bash
flutter pub get
```

If you changed iOS pods or upgraded ML Kit packages, reinstall pods from the `ios/` directory:

```bash
cd ios
pod install
cd ..
```

## Configuration

The app reads translation settings through `--dart-define` values.

### Direct OpenRouter mode

Use this when you want the app to call OpenRouter directly.

```bash
flutter run \
  --dart-define=OPENROUTER_API_KEY=your_api_key \
  --dart-define=OPENROUTER_BASE_URL=https://openrouter.ai/api/v1/chat/completions \
  --dart-define=ENABLE_FALLBACK_TRANSLATION=false
```

### Proxy mode

Use this for the highest translation fidelity in production. The app talks to your own HTTPS proxy, which then calls OpenAI server-side.

```bash
flutter run \
  --dart-define=TRANSLATION_PROXY_URL=https://your-domain.example/api/v1/chat/completions \
  --dart-define=ENABLE_FALLBACK_TRANSLATION=false
```

If the proxy is unavailable, you can temporarily re-enable fallback translation with `--dart-define=ENABLE_FALLBACK_TRANSLATION=true`, but that will reduce consistency compared with proxy mode.

## Secure Proxy Example

See `server/openai_translation_proxy.mjs` for a minimal Node.js proxy that accepts OpenRouter-compatible chat-completions requests and forwards them to OpenAI using a server-side API key.

Set these environment variables on the proxy host:

- `OPENAI_API_KEY`
- `OPENAI_MODEL` (optional, default: `gpt-4o-mini`)
- `PORT` (optional, default: `8787`)

## Build

```bash
flutter analyze
flutter test
flutter build apk --debug
```

For Android release builds:

```bash
flutter build appbundle --release
```

For iOS release builds on macOS:

```bash
flutter build ios --release --no-codesign
```

## OCR Language Support

The OCR screens are limited to languages and scripts that ML Kit can recognize in this app:

- Latin-based languages such as English, Spanish, French, German, Italian, and Portuguese
- Devanagari languages such as Hindi and Marathi
- Chinese
- Japanese
- Korean

## Deployment Notes

- Keep `ENABLE_FALLBACK_TRANSLATION=false` in production proxy mode for consistent results.
- Serve the translation proxy over HTTPS.
- Use release signing for Android and iOS when preparing store builds.
- Run `pod install` after changing iOS ML Kit pods.

## Project Structure

- `lib/services/translator_service.dart` - translation engine
- `lib/services/app_config.dart` - runtime config
- `lib/services/ocr_service.dart` - script-aware OCR helper
- `lib/services/video_service.dart` - sampled video OCR
- `lib/screens/` - UI screens
- `server/openai_translation_proxy.mjs` - secure proxy example

## License

This project does not currently include a separate license file.