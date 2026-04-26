import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import '../models/language.dart';
import '../providers/translation_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/connectivity_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';
import '../widgets/liquid_background.dart' show LiquidAnimatedBuilder;
import '../utils/permission_helper.dart';

class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});
  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  List<stt.LocaleName> _availableLocales = const <stt.LocaleName>[];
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
    _speechToText.stop();
    _pulseController.dispose();
    super.dispose();
  }

  void _initSpeech() async {
    final available = await _speechToText.initialize(
      onError: (error) {
        setState(() {
          _errorMessage = 'Speech error: ${error.errorMsg}';
          _isListening = false;
        });
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );

    final locales = available
        ? await _speechToText.locales()
        : <stt.LocaleName>[];
    if (!mounted) {
      return;
    }

    setState(() {
      _speechAvailable = available;
      _availableLocales = locales;
    });
  }

  String? _resolveLocaleId(String languageCode) {
    final normalizedCode = languageCode.toLowerCase();

    for (final locale in _availableLocales) {
      final localeId = locale.localeId.toLowerCase().replaceAll('-', '_');
      if (localeId == normalizedCode ||
          localeId.startsWith('${normalizedCode}_')) {
        return locale.localeId;
      }
    }

    return null;
  }

  Future<void> _startListening() async {
    // Request microphone + speech recognition permissions
    if (!await PermissionHelper.requestMicrophone(context)) return;
    if (!mounted) return;
    if (!await PermissionHelper.requestSpeechRecognition(context)) return;
    if (!mounted) return;

    if (!_speechAvailable) {
      setState(
        () => _errorMessage = 'Speech recognition not available on this device',
      );
      return;
    }

    final localeId = _resolveLocaleId(_sourceLang.code);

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
      localeId: localeId,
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
    final connectivity = context.read<ConnectivityProvider>();
    final translationProvider = context.read<TranslationProvider>();
    final historyProvider = context.read<HistoryProvider>();

    if (!connectivity.isOnline) {
      setState(() => _errorMessage = 'No internet connection');
      return;
    }
    setState(() {
      _isTranslating = true;
      _errorMessage = null;
    });
    try {
      final result = await translationProvider.translate(
        text: _recognizedText,
        sourceLang: _sourceLang.code,
        targetLang: _targetLang.code,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _translatedText = result;
        _isTranslating = false;
      });
      await historyProvider.addToHistory(
        sourceText: _recognizedText,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'audio',
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isTranslating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Audio Translation Screen',
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 16, bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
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
                      child: const Icon(
                        Icons.mic_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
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
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppTheme.accentCyan,
                        size: 20,
                      ),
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

              const SizedBox(height: 20),
              Center(
                child: Semantics(
                  button: true,
                  label: _isListening ? 'Stop listening' : 'Start listening',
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
                                color:
                                    (_isListening
                                            ? AppTheme.errorRed
                                            : AppTheme.accentCyan)
                                        .withValues(
                                          alpha: _isListening
                                              ? 0.4 * _pulseAnimation.value
                                              : 0.3,
                                        ),
                                blurRadius: _isListening
                                    ? 30 * _pulseAnimation.value
                                    : 20,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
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

              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: AppTheme.errorRed,
                      fontSize: 13,
                    ),
                  ),
                ),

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
                          Row(
                            children: [
                              Semantics(
                                button: true,
                                label: 'Copy translation',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: _translatedText),
                                    );
                                    HapticFeedback.lightImpact();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Copied to clipboard',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        backgroundColor: AppTheme.accentBlue,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.accentBlue.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.copy_rounded,
                                      color: AppTheme.accentBlue,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: 'Speak translation',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    final settings = context
                                        .read<SettingsProvider>();
                                    context.read<TranslationProvider>().speak(
                                      _translatedText,
                                      languageCode: _targetLang.code,
                                      rate: settings.speechRate,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.accentBlue.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.volume_up_rounded,
                                      color: AppTheme.accentBlue,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
      ),
    );
  }
}
