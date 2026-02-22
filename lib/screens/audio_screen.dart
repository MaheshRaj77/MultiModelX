import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/language.dart';
import '../services/translator_service.dart';
import '../services/history_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';
import '../widgets/liquid_background.dart' show LiquidAnimatedBuilder;

/// Audio (Speech-to-Text) module — FR-A1 through FR-A5.
class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final TranslatorService _translatorService = TranslatorService();
  final HistoryService _historyService = HistoryService();
  final TtsService _ttsService = TtsService();

  Language _sourceLang = Language.supportedLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];

  bool _isListening = false;
  bool _speechAvailable = false;
  bool _isTranslating = false;
  String _recognizedText = '';
  String _translatedText = '';
  String? _errorMessage;
  double _confidence = 0.0;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  void _initSpeech() async {
    _speechAvailable = await _speechToText.initialize(
      onError: (error) {
        setState(() {
          _errorMessage = 'Speech recognition error: ${error.errorMsg}';
          _isListening = false;
        });
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    setState(() {});
  }

  void _startListening() async {
    if (!_speechAvailable) {
      setState(() => _errorMessage = 'Speech recognition not available');
      return;
    }

    setState(() {
      _isListening = true;
      _errorMessage = null;
      _translatedText = '';
    });

    await _speechToText.listen(
      onResult: (result) {
        setState(() {
          _recognizedText = result.recognizedWords;
          _confidence = result.confidence;
        });
      },
      localeId: _sourceLang.code,
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
      ),
    );
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  Future<void> _translate() async {
    if (_recognizedText.trim().isEmpty) {
      setState(() => _errorMessage = 'No text to translate');
      return;
    }

    setState(() {
      _isTranslating = true;
      _errorMessage = null;
    });

    try {
      final result = await _translatorService.translate(
        text: _recognizedText,
        sourceLang: _sourceLang.code,
        targetLang: _targetLang.code,
      );

      setState(() {
        _translatedText = result;
        _isTranslating = false;
      });

      await _historyService.addToHistory(
        sourceText: _recognizedText,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'audio',
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isTranslating = false;
      });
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
                      gradient: const LinearGradient(
                        colors: [AppTheme.accentCyan, AppTheme.accentBlue],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.glowShadow(AppTheme.accentCyan),
                    ),
                    child: const Icon(Icons.mic_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Audio Translation',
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
              child: Row(
                children: [
                  Expanded(
                    child: LanguageSelector(
                      label: 'SPEAK IN',
                      selectedLanguage: _sourceLang,
                      onChanged: (lang) => setState(() => _sourceLang = lang),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded,
                        color: AppTheme.accentCyan, size: 20),
                  ),
                  Expanded(
                    child: LanguageSelector(
                      label: 'TRANSLATE TO',
                      selectedLanguage: _targetLang,
                      onChanged: (lang) => setState(() => _targetLang = lang),
                    ),
                  ),
                ],
              ),
            ),

            // Microphone button
            const SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onTap: _isListening ? _stopListening : _startListening,
                child: LiquidAnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _isListening
                            ? const LinearGradient(
                                colors: [
                                  AppTheme.errorRed,
                                  AppTheme.accentPink,
                                ],
                              )
                            : const LinearGradient(
                                colors: [
                                  AppTheme.accentCyan,
                                  AppTheme.accentBlue,
                                ],
                              ),
                        boxShadow: [
                          BoxShadow(
                            color: (_isListening
                                    ? AppTheme.errorRed
                                    : AppTheme.accentCyan)
                                .withValues(
                                    alpha: _isListening
                                        ? 0.4 * _pulseAnimation.value
                                        : 0.3),
                            blurRadius:
                                _isListening ? 30 * _pulseAnimation.value : 20,
                            spreadRadius: _isListening ? 5 : 0,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isListening
                            ? Icons.stop_rounded
                            : Icons.mic_rounded,
                        color: Colors.white,
                        size: 48,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                _isListening ? 'Listening... Tap to stop' : 'Tap to speak',
                style: TextStyle(
                  color: _isListening
                      ? AppTheme.accentCyan
                      : AppTheme.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Confidence
            if (_confidence > 0)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Confidence: ${(_confidence * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),

            // Recognized text
            if (_recognizedText.isNotEmpty) ...[
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RECOGNIZED TEXT',
                      style: TextStyle(
                        color: AppTheme.accentCyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _recognizedText,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: LiquidButton(
                  label: 'Translate',
                  icon: Icons.translate_rounded,
                  isLoading: _isTranslating,
                  onPressed: _isTranslating ? null : _translate,
                  gradient: const LinearGradient(
                    colors: [AppTheme.accentCyan, AppTheme.accentBlue],
                  ),
                ),
              ),
            ],

            // Error
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppTheme.errorRed, fontSize: 13),
                ),
              ),

            // Translated text
            if (_translatedText.isNotEmpty)
              GlassCard(
                backgroundColor: AppTheme.accentCyan,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TRANSLATION',
                          style: TextStyle(
                            color: AppTheme.accentBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _ttsService.speak(
                            _translatedText,
                            languageCode: _targetLang.code,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.accentBlue.withValues(alpha: 0.15),
                            ),
                            child: const Icon(Icons.volume_up_rounded,
                                color: AppTheme.accentBlue, size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _translatedText,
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
