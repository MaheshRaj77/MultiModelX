import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/language.dart';
import '../providers/translation_provider.dart';
import '../providers/history_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/settings_provider.dart';
import '../services/ocr_service.dart';
import '../services/video_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';
import '../widgets/loading_overlay.dart';

class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key});
  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  final ImagePicker _picker = ImagePicker();
  final VideoService _videoService = VideoService();
  Language _sourceLang = OcrService.supportedSourceLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];
  File? _selectedVideo;
  String _extractedText = '';
  String _translatedText = '';
  bool _isProcessing = false;
  bool _isTranslating = false;
  bool _isSpeaking = false;
  String? _errorMessage;

  @override
  void dispose() {
    _videoService.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 3),
      );

      if (video != null) {
        setState(() {
          _selectedVideo = File(video.path);
          _extractedText = '';
          _translatedText = '';
          _errorMessage = null;
        });
        await _extractFromVideo();
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to pick video: $e');
    }
  }

  Future<void> _extractFromVideo() async {
    final selectedVideo = _selectedVideo;
    if (selectedVideo == null) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final text = await _videoService.extractTextFromVideo(
        selectedVideo.path,
        sourceLanguageCode: _sourceLang.code,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _extractedText = text;
        _isProcessing = false;
      });

      if (text.trim().isEmpty) {
        setState(
          () => _errorMessage = 'No readable text found in sampled frames.',
        );
      }
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isProcessing = false;
      });
    }
  }

  Future<void> _translate() async {
    if (_extractedText.trim().isEmpty) {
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
        text: _extractedText,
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
        sourceText: _extractedText,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'video',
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

  Future<void> _copyOutput() async {
    if (_translatedText.isEmpty) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: _translatedText));
    HapticFeedback.lightImpact();
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Copied to clipboard',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.accentOrange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _speakOutput() async {
    if (_translatedText.isEmpty) {
      return;
    }

    final translationProvider = context.read<TranslationProvider>();
    final settings = context.read<SettingsProvider>();

    if (_isSpeaking) {
      await translationProvider.stopSpeaking();
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
      return;
    }

    setState(() => _isSpeaking = true);
    try {
      await translationProvider.speak(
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

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Video Translation Screen',
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 4, bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.accentOrange, AppTheme.accentPink],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: AppTheme.glowShadow(AppTheme.accentOrange),
                      ),
                      child: const Icon(
                        Icons.video_library_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Video',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Sampled Frame OCR',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              _buildInfoBanner(),

              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: LanguageSelector(
                        label: 'FROM',
                        selectedLanguage: _sourceLang,
                        onChanged: (l) => setState(() => _sourceLang = l),
                        languages: OcrService.supportedSourceLanguages,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppTheme.accentOrange.withValues(alpha: 0.7),
                        size: 20,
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
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Semantics(
                  button: true,
                  label: 'Select a video',
                  child: GestureDetector(
                    onTap: _pickVideo,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMedium,
                            ),
                            border: Border.all(
                              color: AppTheme.accentOrange.withValues(
                                alpha: 0.3,
                              ),
                              width: 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.video_file_rounded,
                                color: AppTheme.accentOrange.withValues(
                                  alpha: 0.7,
                                ),
                                size: 48,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Select Video',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Text is extracted from multiple sampled frames',
                                style: TextStyle(
                                  color: AppTheme.textMuted.withValues(
                                    alpha: 0.6,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (_selectedVideo != null)
                GlassCard(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentOrange.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: AppTheme.accentOrange,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedVideo!.path.split('/').last,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_isProcessing)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: LoadingOverlay(
                      message: 'Sampling frames and scanning text…',
                      accentColor: AppTheme.accentOrange,
                    ),
                  ),
                ),

              if (_extractedText.isNotEmpty) ...[
                TintedGlassCard(
                  tint: AppTheme.accentOrange,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.accentOrange,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Text(
                            'EXTRACTED TEXT',
                            style: TextStyle(
                              color: AppTheme.accentOrange,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        _extractedText,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: LiquidButton(
                    label: 'Translate',
                    icon: Icons.auto_awesome_rounded,
                    isLoading: _isTranslating,
                    onPressed: _isTranslating ? null : _translate,
                    glowColor: AppTheme.accentOrange,
                    gradient: const LinearGradient(
                      colors: [AppTheme.accentOrange, AppTheme.accentPink],
                    ),
                  ),
                ),
              ],

              if (_isTranslating)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: LoadingOverlay(
                      message: 'Translating…',
                      accentColor: AppTheme.accentOrange,
                    ),
                  ),
                ),

              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: TintedGlassCard(
                    tint: AppTheme.errorRed,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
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

              if (_translatedText.isNotEmpty)
                TintedGlassCard(
                  tint: AppTheme.accentOrange,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.accentOrange,
                                ),
                              ),
                              const SizedBox(width: 7),
                              const Text(
                                'TRANSLATION',
                                style: TextStyle(
                                  color: AppTheme.accentOrange,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _copyOutput,
                                child: const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Icon(
                                    Icons.copy_rounded,
                                    color: AppTheme.textSecondary,
                                    size: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _speakOutput,
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Icon(
                                    _isSpeaking
                                        ? Icons.stop_circle_outlined
                                        : Icons.volume_up_rounded,
                                    color: AppTheme.textSecondary,
                                    size: 18,
                                  ),
                                ),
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

  Widget _buildInfoBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.accentOrange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(
                color: AppTheme.accentOrange.withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.accentOrange,
                  size: 16,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'For best results, use clear videos where text remains visible for at least 1 second.',
                    style: TextStyle(
                      color: AppTheme.accentOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
