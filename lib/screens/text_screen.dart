import 'package:flutter/material.dart';
import '../models/language.dart';
import '../services/translator_service.dart';
import '../services/history_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';

/// Text translation module — FR-T1 through FR-T5.
class TextScreen extends StatefulWidget {
  const TextScreen({super.key});

  @override
  State<TextScreen> createState() => _TextScreenState();
}

class _TextScreenState extends State<TextScreen> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _outputController = TextEditingController();

  final TranslatorService _translatorService = TranslatorService();
  final HistoryService _historyService = HistoryService();
  final TtsService _ttsService = TtsService();

  Language _sourceLang = Language.supportedLanguages[0]; // English
  Language _targetLang = Language.supportedLanguages[1]; // Hindi

  bool _isTranslating = false;
  bool _isSpeaking = false;
  String? _errorMessage;

  @override
  void dispose() {
    _inputController.dispose();
    _outputController.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    if (_inputController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please enter text to translate');
      return;
    }

    setState(() {
      _isTranslating = true;
      _errorMessage = null;
    });

    try {
      final result = await _translatorService.translate(
        text: _inputController.text.trim(),
        sourceLang: _sourceLang.code,
        targetLang: _targetLang.code,
      );

      setState(() {
        _outputController.text = result;
        _isTranslating = false;
      });

      // Save to history
      await _historyService.addToHistory(
        sourceText: _inputController.text.trim(),
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'text',
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isTranslating = false;
      });
    }
  }

  void _swapLanguages() {
    setState(() {
      final temp = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = temp;

      final tempText = _inputController.text;
      _inputController.text = _outputController.text;
      _outputController.text = tempText;
    });
  }

  Future<void> _speakOutput() async {
    if (_outputController.text.isEmpty) return;

    if (_isSpeaking) {
      await _ttsService.stop();
      setState(() => _isSpeaking = false);
    } else {
      setState(() => _isSpeaking = true);
      await _ttsService.speak(
        _outputController.text,
        languageCode: _targetLang.code,
      );
      setState(() => _isSpeaking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(top: 16, bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: AppTheme.accentGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.glowShadow(AppTheme.accentBlue),
                    ),
                    child: const Icon(Icons.text_fields_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Text Translation',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Language selectors
            GlassCard(
              child: Column(
                children: [
                  LanguageSelector(
                    label: 'FROM',
                    selectedLanguage: _sourceLang,
                    onChanged: (lang) => setState(() => _sourceLang = lang),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: GestureDetector(
                      onTap: _swapLanguages,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentBlue.withValues(alpha: 0.15),
                          border: Border.all(
                            color: AppTheme.accentBlue.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(Icons.swap_vert_rounded,
                            color: AppTheme.accentBlue, size: 22),
                      ),
                    ),
                  ),
                  LanguageSelector(
                    label: 'TO',
                    selectedLanguage: _targetLang,
                    onChanged: (lang) => setState(() => _targetLang = lang),
                  ),
                ],
              ),
            ),

            // Input field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: GlassTextField(
                controller: _inputController,
                hintText: 'Enter text to translate...',
                maxLines: 5,
                prefixIcon: Icons.edit_note_rounded,
              ),
            ),

            // Translate button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: LiquidButton(
                label: 'Translate',
                icon: Icons.translate_rounded,
                isLoading: _isTranslating,
                onPressed: _isTranslating ? null : _translate,
              ),
            ),

            // Error message
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppTheme.errorRed, fontSize: 13),
                ),
              ),

            // Output with TTS
            if (_outputController.text.isNotEmpty)
              GlassCard(
                backgroundColor: AppTheme.accentBlue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Translation',
                          style: TextStyle(
                            color: AppTheme.accentBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                        ),
                        GestureDetector(
                          onTap: _speakOutput,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.accentBlue.withValues(alpha: 0.15),
                            ),
                            child: Icon(
                              _isSpeaking
                                  ? Icons.stop_rounded
                                  : Icons.volume_up_rounded,
                              color: AppTheme.accentBlue,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _outputController.text,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
