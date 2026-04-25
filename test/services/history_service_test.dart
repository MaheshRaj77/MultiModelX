import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:multimodal_translator/services/history_service.dart';

void main() {
  group('HistoryService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('starts with empty history', () async {
      final service = HistoryService();
      final history = await service.getHistory();
      expect(history, isEmpty);
    });

    test('adds items to history', () async {
      final service = HistoryService();
      await service.addToHistory(
        sourceText: 'Hello',
        translatedText: 'Hola',
        sourceLanguage: 'English',
        targetLanguage: 'Spanish',
        module: 'text',
      );
      final history = await service.getHistory();
      expect(history.length, 1);
      expect(history.first.sourceText, 'Hello');
      expect(history.first.translatedText, 'Hola');
      expect(history.first.module, 'text');
    });

    test('newest items appear first', () async {
      final service = HistoryService();
      await service.addToHistory(
        sourceText: 'First',
        translatedText: 'Primero',
        sourceLanguage: 'English',
        targetLanguage: 'Spanish',
        module: 'text',
      );
      await service.addToHistory(
        sourceText: 'Second',
        translatedText: 'Segundo',
        sourceLanguage: 'English',
        targetLanguage: 'Spanish',
        module: 'text',
      );
      final history = await service.getHistory();
      expect(history.length, 2);
      expect(history.first.sourceText, 'Second');
    });

    test('clears history', () async {
      final service = HistoryService();
      await service.addToHistory(
        sourceText: 'Hello',
        translatedText: 'Hola',
        sourceLanguage: 'English',
        targetLanguage: 'Spanish',
        module: 'text',
      );
      await service.clearHistory();
      final history = await service.getHistory();
      expect(history, isEmpty);
    });

    test('caps at 100 items', () async {
      final service = HistoryService();
      for (int i = 0; i < 105; i++) {
        await service.addToHistory(
          sourceText: 'Text $i',
          translatedText: 'Translation $i',
          sourceLanguage: 'English',
          targetLanguage: 'Spanish',
          module: 'text',
        );
      }
      final history = await service.getHistory();
      expect(history.length, lessThanOrEqualTo(100));
    });
  });
}
