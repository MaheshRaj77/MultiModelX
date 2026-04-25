import 'package:flutter/foundation.dart';
import '../models/translation_result.dart';
import '../services/history_service.dart';

/// Reactive history state shared across all screens.
class HistoryProvider extends ChangeNotifier {
  final HistoryService _historyService = HistoryService();

  List<TranslationResult> _history = [];
  bool _isLoading = false;

  List<TranslationResult> get history => _history;
  bool get isLoading => _isLoading;

  Future<void> loadHistory() async {
    _isLoading = true;
    notifyListeners();
    _history = await _historyService.getHistory();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addToHistory({
    required String sourceText,
    required String translatedText,
    required String sourceLanguage,
    required String targetLanguage,
    required String module,
  }) async {
    await _historyService.addToHistory(
      sourceText: sourceText,
      translatedText: translatedText,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
      module: module,
    );
    // Reload to keep in sync
    _history = await _historyService.getHistory();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _historyService.clearHistory();
    _history = [];
    notifyListeners();
  }
}
