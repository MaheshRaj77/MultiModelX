import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/language.dart';
import '../providers/translation_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/connectivity_provider.dart';
import '../services/translator_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';
import '../widgets/loading_overlay.dart';

class TextScreen extends StatefulWidget {
  const TextScreen({super.key});
  @override
  State<TextScreen> createState() => _TextScreenState();
}

class _TextScreenState extends State<TextScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  Language _sourceLang = Language.supportedLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];
  bool _isTranslating = false;
  bool _isSpeaking = false;
  String? _errorMessage;
  String _translatedText = '';
  late AnimationController _resultController;
  late Animation<double> _resultFade;
  late Animation<Offset> _resultSlide;

  @override
  void initState() {
    super.initState();
    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _resultFade = CurvedAnimation(
      parent: _resultController,
      curve: Curves.easeOut,
    );
    _resultSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _resultController,
            curve: Curves.easeOutCubic,
          ),
        );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    final text = _inputController.text.trim();
    final connectivity = context.read<ConnectivityProvider>();
    final translationProvider = context.read<TranslationProvider>();
    final historyProvider = context.read<HistoryProvider>();

    if (text.isEmpty) {
      setState(() => _errorMessage = 'Please enter text to translate');
      return;
    }
    if (text.length > TranslatorService.maxInputLength) {
      setState(
        () => _errorMessage =
            'Text exceeds ${TranslatorService.maxInputLength} characters',
      );
      return;
    }
    if (!connectivity.isOnline) {
      setState(() => _errorMessage = 'No internet connection');
      return;
    }
    setState(() {
      _isTranslating = true;
      _errorMessage = null;
      _translatedText = '';
    });
    _resultController.reset();
    try {
      final result = await translationProvider.translate(
        text: text,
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
      _resultController.forward();
      await historyProvider.addToHistory(
        sourceText: text,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'text',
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

  void _swapLanguages() {
    HapticFeedback.lightImpact();
    setState(() {
      final tmp = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = tmp;
      final tmpText = _inputController.text;
      _inputController.text = _translatedText;
      _translatedText = tmpText;
    });
  }

  Future<void> _speakOutput() async {
    if (_translatedText.isEmpty) return;
    final provider = context.read<TranslationProvider>();
    final settings = context.read<SettingsProvider>();
    if (_isSpeaking) {
      await provider.stopSpeaking();
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    } else {
      setState(() => _isSpeaking = true);
      try {
        await provider.speak(
          _translatedText,
          languageCode: _targetLang.code,
          rate: settings.speechRate,
        );
      } finally {
        if (mounted) {
          setState(() => _isSpeaking = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Text Translation Screen',
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 4, bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 4),
              _buildLanguageCard(),
              _buildInputCard(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Semantics(
                  button: true,
                  label: 'Translate text',
                  child: LiquidButton(
                    label: 'Translate',
                    icon: Icons.auto_awesome_rounded,
                    isLoading: _isTranslating,
                    onPressed: _isTranslating ? null : _translate,
                    glowColor: AppTheme.accentBlue,
                  ),
                ),
              ),
              if (_errorMessage != null) _buildError(),
              if (_isTranslating) _buildLoadingCard(),
              if (_translatedText.isNotEmpty && !_isTranslating)
                _buildResultCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppTheme.glowShadow(AppTheme.accentBlue),
            ),
            child: const Icon(
              Icons.text_fields_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Text',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                'Translation',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageCard() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: LanguageSelector(
              label: 'FROM',
              selectedLanguage: _sourceLang,
              onChanged: (l) => setState(() => _sourceLang = l),
            ),
          ),
          Semantics(
            button: true,
            label: 'Swap languages',
            child: GestureDetector(
              onTap: _swapLanguages,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentBlue.withValues(alpha: 0.12),
                  border: Border.all(
                    color: AppTheme.accentBlue.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  color: AppTheme.accentBlue,
                  size: 20,
                ),
              ),
            ),
          ),
          Expanded(
            child: LanguageSelector(
              label: 'TO',
              selectedLanguage: _targetLang,
              onChanged: (l) => setState(() => _targetLang = l),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard() {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          GlassTextField(
            controller: _inputController,
            hintText: 'Type or paste text here…',
            maxLines: 5,
            prefixIcon: Icons.edit_note_rounded,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 4),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _inputController,
              builder: (context, value, child) {
                final len = value.text.length;
                final over = len > TranslatorService.maxInputLength;
                return Text(
                  '$len / ${TranslatorService.maxInputLength}',
                  style: TextStyle(
                    color: over ? AppTheme.errorRed : AppTheme.textMuted,
                    fontSize: 11,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Semantics(
        liveRegion: true,
        child: TintedGlassCard(
          tint: AppTheme.errorRed,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: EdgeInsets.zero,
          child: Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppTheme.errorRed,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: AppTheme.errorRed,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Center(
        child: LoadingOverlay(
          message: 'Translating…',
          accentColor: AppTheme.accentBlue,
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return FadeTransition(
      opacity: _resultFade,
      child: SlideTransition(
        position: _resultSlide,
        child: TintedGlassCard(
          tint: AppTheme.accentBlue,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentBlue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'TRANSLATION',
                        style: TextStyle(
                          color: AppTheme.accentBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _ActionChip(
                        icon: Icons.copy_rounded,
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
                      ),
                      const SizedBox(width: 8),
                      _ActionChip(
                        icon: _isSpeaking
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                        onTap: _speakOutput,
                        color: _isSpeaking ? AppTheme.errorRed : null,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                _translatedText,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  height: 1.65,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  const _ActionChip({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.textSecondary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.2), width: 0.8),
        ),
        child: Icon(icon, color: c, size: 17),
      ),
    );
  }
}
