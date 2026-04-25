import 'package:flutter_test/flutter_test.dart';
import 'package:multimodal_translator/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SettingsProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('initializes with defaults', () async {
      final provider = SettingsProvider();
      await provider.initialize();
      expect(provider.speechRate, 0.5);
      expect(provider.pitch, 1.0);
    });

    test('persists speech rate changes', () async {
      final provider = SettingsProvider();
      await provider.initialize();
      await provider.setSpeechRate(0.8);
      expect(provider.speechRate, 0.8);

      // Verify persistence
      final provider2 = SettingsProvider();
      await provider2.initialize();
      expect(provider2.speechRate, 0.8);
    });

    test('clamps speech rate within bounds', () async {
      final provider = SettingsProvider();
      await provider.initialize();
      await provider.setSpeechRate(5.0);
      expect(provider.speechRate, 1.0);
      await provider.setSpeechRate(-1.0);
      expect(provider.speechRate, 0.1);
    });

    test('clamps pitch within bounds', () async {
      final provider = SettingsProvider();
      await provider.initialize();
      await provider.setPitch(10.0);
      expect(provider.pitch, 2.0);
      await provider.setPitch(0.0);
      expect(provider.pitch, 0.5);
    });
  });
}
