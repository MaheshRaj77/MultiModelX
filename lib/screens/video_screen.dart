import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../models/language.dart';
import '../services/translator_service.dart';
import '../services/history_service.dart';
import '../services/ocr_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';

/// Video module — FR-V1 through FR-V5.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key});

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocrService = OcrService();
  final TranslatorService _translatorService = TranslatorService();
  final HistoryService _historyService = HistoryService();
  final TtsService _ttsService = TtsService();

  Language _sourceLang = Language.supportedLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];

  File? _selectedVideo;
  VideoPlayerController? _videoController;
  String _extractedText = '';
  String _translatedText = '';
  bool _isProcessing = false;
  bool _isTranslating = false;
  String? _errorMessage;
  double _processProgress = 0.0;

  @override
  void dispose() {
    _videoController?.dispose();
    _ocrService.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );
      if (video != null) {
        setState(() {
          _selectedVideo = File(video.path);
          _extractedText = '';
          _translatedText = '';
          _errorMessage = null;
          _processProgress = 0.0;
        });

        // Initialize video player
        _videoController?.dispose();
        _videoController = VideoPlayerController.file(_selectedVideo!)
          ..initialize().then((_) {
            setState(() {});
          });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to pick video: $e');
    }
  }

  Future<void> _processVideo() async {
    if (_selectedVideo == null) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _processProgress = 0.0;
    });

    try {
      setState(() => _processProgress = 0.3);

      // Pick a frame/screenshot from the video for OCR
      // Future: Use FFmpeg to extract multiple frames automatically
      final XFile? frameImage = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 90,
      );

      if (frameImage == null) {
        setState(() {
          _isProcessing = false;
          _errorMessage = 'No frame selected';
        });
        return;
      }

      setState(() => _processProgress = 0.6);

      final text = await _ocrService.extractTextFromImage(File(frameImage.path));

      setState(() {
        _processProgress = 1.0;
        _extractedText = text;
        _isProcessing = false;
      });

      if (text.isEmpty) {
        setState(() => _errorMessage = 'No text found in the video frame');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Video processing failed: $e';
        _isProcessing = false;
      });
    }
  }

  Future<void> _translate() async {
    if (_extractedText.trim().isEmpty) return;

    setState(() {
      _isTranslating = true;
      _errorMessage = null;
    });

    try {
      final result = await _translatorService.translate(
        text: _extractedText,
        sourceLang: _sourceLang.code,
        targetLang: _targetLang.code,
      );

      setState(() {
        _translatedText = result;
        _isTranslating = false;
      });

      await _historyService.addToHistory(
        sourceText: _extractedText,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'video',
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
                        colors: [AppTheme.warningAmber, AppTheme.accentPink],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.glowShadow(AppTheme.warningAmber),
                    ),
                    child: const Icon(Icons.videocam_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Video Translation',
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
                      label: 'FROM',
                      selectedLanguage: _sourceLang,
                      onChanged: (lang) => setState(() => _sourceLang = lang),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded,
                        color: AppTheme.warningAmber, size: 20),
                  ),
                  Expanded(
                    child: LanguageSelector(
                      label: 'TO',
                      selectedLanguage: _targetLang,
                      onChanged: (lang) => setState(() => _targetLang = lang),
                    ),
                  ),
                ],
              ),
            ),

            // Pick video button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: LiquidButton(
                label: 'Select Video',
                icon: Icons.video_library_rounded,
                onPressed: _pickVideo,
                gradient: const LinearGradient(
                  colors: [AppTheme.warningAmber, AppTheme.accentPink],
                ),
              ),
            ),

            // Video preview
            if (_videoController != null &&
                _videoController!.value.isInitialized)
              GlassCard(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: VideoPlayer(_videoController!),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (_videoController!.value.isPlaying) {
                              _videoController!.pause();
                            } else {
                              _videoController!.play();
                            }
                            setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.accentBlue.withValues(alpha: 0.2),
                            ),
                            child: Icon(
                              _videoController!.value.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: AppTheme.accentBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Process video button
            if (_selectedVideo != null && _extractedText.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: LiquidButton(
                  label: 'Extract Text from Frame',
                  icon: Icons.text_snippet_rounded,
                  isLoading: _isProcessing,
                  onPressed: _isProcessing ? null : _processVideo,
                ),
              ),

            // Processing progress
            if (_isProcessing)
              GlassCard(
                child: Column(
                  children: [
                    const Text(
                      'Processing video frames...',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _processProgress > 0 ? _processProgress : null,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.warningAmber),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),

            // Extracted text
            if (_extractedText.isNotEmpty) ...[
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EXTRACTED TEXT',
                      style: TextStyle(
                        color: AppTheme.warningAmber,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _extractedText,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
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
                backgroundColor: AppTheme.accentBlue,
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
