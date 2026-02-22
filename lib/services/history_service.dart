import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/translation_result.dart';
import 'package:uuid/uuid.dart';

/// Local history storage service using SharedPreferences.
class HistoryService {
  static const String _historyKey = 'translation_history';
  static const _uuid = Uuid();

  Future<List<TranslationResult>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_historyKey) ?? [];
    return jsonList
        .map((s) => TranslationResult.fromJson(json.decode(s)))
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<void> addToHistory({
    required String sourceText,
    required String translatedText,
    required String sourceLanguage,
    required String targetLanguage,
    required String module,
  }) async {
    final result = TranslationResult(
      id: _uuid.v4(),
      sourceText: sourceText,
      translatedText: translatedText,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
      module: module,
      timestamp: DateTime.now(),
    );

    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_historyKey) ?? [];
    jsonList.insert(0, json.encode(result.toJson()));

    // Keep last 100 translations
    if (jsonList.length > 100) {
      jsonList.removeRange(100, jsonList.length);
    }

    await prefs.setStringList(_historyKey, jsonList);
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}
