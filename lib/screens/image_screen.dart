import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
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
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/liquid_button.dart';
import '../widgets/loading_overlay.dart';
import '../utils/permission_helper.dart';

class ImageScreen extends StatefulWidget {
  const ImageScreen({super.key});
  @override
  State<ImageScreen> createState() => _ImageScreenState();
}

class _ImageScreenState extends State<ImageScreen>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocrService = OcrService();
  Language _sourceLang = Language.supportedLanguages[0];
  Language _targetLang = Language.supportedLanguages[1];
  XFile? _selectedImage;
  String _extractedText = '';
  String _translatedText = '';
  bool _isProcessing = false;
  bool _isTranslating = false;
  bool _isSpeaking = false;
  String? _errorMessage;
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
    _ocrService.dispose();
    _resultController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!kIsWeb) {
      if (source == ImageSource.camera) {
        final granted = await PermissionHelper.requestCamera(context);
        if (!granted) return;
      } else {
        final granted = await PermissionHelper.requestGallery(context);
        if (!granted) return;
      }
    }
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImage = image;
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

    if (kIsWeb) {
      setState(() {
        _isProcessing = false;
        _errorMessage =
            'Image OCR is not supported on web in this build. Use Android, iOS, or macOS for image translation.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });
    try {
      final text = await _ocrService.extractTextFromPath(
        _selectedImage!.path,
        sourceLanguageCode: _sourceLang.code,
      );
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
      _translatedText = '';
    });
    _resultController.reset();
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
      _resultController.forward();
      await historyProvider.addToHistory(
        sourceText: _extractedText,
        translatedText: result,
        sourceLanguage: _sourceLang.name,
        targetLanguage: _targetLang.name,
        module: 'image',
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
      label: 'Image Translation Screen',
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
              _buildLanguageRow(),
              _buildPickerCard(),
              if (_selectedImage != null) _buildImagePreview(),
              if (_isProcessing) _buildOcrLoading(),
              if (_extractedText.isNotEmpty) _buildExtractedCard(),
              if (_extractedText.isNotEmpty && !_isTranslating)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: LiquidButton(
                    label: 'Translate Text',
                    icon: Icons.auto_awesome_rounded,
                    isLoading: _isTranslating,
                    onPressed: _isTranslating ? null : _translate,
                    glowColor: AppTheme.accentPink,
                    gradient: const LinearGradient(
                      colors: [AppTheme.accentPink, AppTheme.accentPurple],
                    ),
                  ),
                ),
              if (_isTranslating)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Center(
                    child: LoadingOverlay(
                      message: 'Translating…',
                      accentColor: AppTheme.accentPurple,
                    ),
                  ),
                ),
              if (_errorMessage != null) _buildError(),
              if (_translatedText.isNotEmpty && !_isTranslating)
                _buildResultCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.accentPink, AppTheme.accentPurple],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppTheme.glowShadow(AppTheme.accentPink),
          ),
          child: const Icon(Icons.image_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Image',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'OCR + Translation',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _buildLanguageRow() => GlassCard(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: LanguageSelector(
            label: 'FROM',
            selectedLanguage: _sourceLang,
            onChanged: (l) => setState(() => _sourceLang = l),
            languages: Language.supportedLanguages,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Icon(
            Icons.arrow_forward_rounded,
            color: AppTheme.accentPink.withValues(alpha: 0.7),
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
  );

  Widget _buildPickerCard() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: _PickerButton(
            icon: Icons.photo_camera_rounded,
            label: 'Camera',
            gradient: const LinearGradient(
              colors: [AppTheme.accentPink, AppTheme.accentPurple],
            ),
            onTap: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PickerButton(
            icon: Icons.photo_library_rounded,
            label: 'Gallery',
            gradient: const LinearGradient(
              colors: [AppTheme.accentPurple, AppTheme.accentIndigo],
            ),
            onTap: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    ),
  );

  Widget _buildImagePreview() => GlassCard(
    padding: const EdgeInsets.all(8),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: kIsWeb
          ? Image.network(
              _selectedImage!.path,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 180,
                color: Colors.white.withValues(alpha: 0.04),
                alignment: Alignment.center,
                child: const Text(
                  'Unable to preview selected image',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            )
          : Image.file(
              File(_selectedImage!.path),
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
    ),
  );

  Widget _buildOcrLoading() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Center(
      child: LoadingOverlay(
        message: 'Scanning text…',
        accentColor: AppTheme.accentPink,
      ),
    ),
  );

  Widget _buildExtractedCard() => TintedGlassCard(
    tint: AppTheme.accentPurple,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(label: 'EXTRACTED TEXT', color: AppTheme.accentPurple),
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
  );

  Widget _buildError() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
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
              style: const TextStyle(color: AppTheme.errorRed, fontSize: 13),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildResultCard() => FadeTransition(
    opacity: _resultFade,
    child: SlideTransition(
      position: _resultSlide,
      child: TintedGlassCard(
        tint: AppTheme.accentPink,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SectionLabel(label: 'TRANSLATION', color: AppTheme.accentPink),
                Row(
                  children: [
                    _ActionChip(
                      icon: Icons.copy_rounded,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: _translatedText));
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Copied to clipboard',
                              style: TextStyle(color: Colors.white),
                            ),
                            backgroundColor: AppTheme.accentPink,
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
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final LinearGradient gradient;
  final VoidCallback onTap;
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradient.colors
                      .cast<Color>()
                      .map((c) => c.withValues(alpha: 0.18))
                      .toList(),
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                border: Border.all(
                  color: gradient.colors.first.withValues(alpha: 0.3),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (b) => gradient.createShader(b),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 8),
                  ShaderMask(
                    shaderCallback: (b) => gradient.createShader(b),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final Color color;
  const _SectionLabel({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 7),
      Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    ],
  );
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
