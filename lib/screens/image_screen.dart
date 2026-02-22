import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/language.dart';
import '../services/translator_service.dart';
import '../services/history_service.dart';
import '../services/ocr_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';

/// Image OCR module — FR-I1 through FR-I5.
class ImageScreen extends StatefulWidget {
  const ImageScreen({super.key});

  @override
  State<ImageScreen> createState() => _ImageScreenState();
}

class _ImageScreenState extends State<ImageScreen> {
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocrService = OcrService();
  final TranslatorService _translatorService = TranslatorService();
  final HistoryService _historyService = HistoryService();
  final TtsService _ttsService = TtsService();

  Language _sourceLang = Language.supportedLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];

  File? _selectedImage;
  String _extractedText = '';
  String _translatedText = '';
  bool _isProcessing = false;
  bool _isTranslating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _ocrService.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _extractedText = '';
          _translatedText = '';
          _errorMessage = null;
        });
        await _performOcr();
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to pick image: $e');
    }
  }

  Future<void> _performOcr() async {
    if (_selectedImage == null) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final text = await _ocrService.extractTextFromImage(_selectedImage!);
      setState(() {
        _extractedText = text;
        _isProcessing = false;
      });

      if (text.isEmpty) {
        setState(() => _errorMessage = 'No text found in the image');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'OCR failed: $e';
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
        module: 'image',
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
                        colors: [AppTheme.accentPink, AppTheme.accentPurple],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.glowShadow(AppTheme.accentPink),
                    ),
                    child: const Icon(Icons.image_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Image OCR',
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
                        color: AppTheme.accentBlue, size: 20),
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

            // Image source buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: LiquidButton(
                      label: 'Gallery',
                      icon: Icons.photo_library_rounded,
                      onPressed: () => _pickImage(ImageSource.gallery),
                      gradient: const LinearGradient(
                        colors: [AppTheme.accentPurple, AppTheme.accentPink],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LiquidButton(
                      label: 'Camera',
                      icon: Icons.camera_alt_rounded,
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                ],
              ),
            ),

            // Selected image preview
            if (_selectedImage != null)
              GlassCard(
                padding: const EdgeInsets.all(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    _selectedImage!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

            // Processing indicator
            if (_isProcessing)
              const GlassCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: AppTheme.accentBlue,
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Extracting text...',
                      style: TextStyle(color: AppTheme.textSecondary),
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
                        color: AppTheme.accentPurple,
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
