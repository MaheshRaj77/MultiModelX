import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../models/language.dart';

/// Apple visionOS-style frosted glass language selector.
class LanguageSelector extends StatelessWidget {
  final Language selectedLanguage;
  final ValueChanged<Language> onChanged;
  final String label;
  final List<Language> languages;

  const LanguageSelector({
    super.key,
    required this.selectedLanguage,
    required this.onChanged,
    required this.label,
    List<Language>? languages,
  }) : languages = languages ?? Language.supportedLanguages;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 0.8,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Language>(
                  value: selectedLanguage,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF13132E),
                  icon: const Icon(
                    Icons.expand_more_rounded,
                    color: AppTheme.accentBlue,
                    size: 20,
                  ),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  onChanged: (lang) {
                    if (lang != null) {
                      HapticFeedback.selectionClick();
                      onChanged(lang);
                    }
                  },
                  items: languages.map((lang) {
                    final isSelected = lang == selectedLanguage;
                    return DropdownMenuItem<Language>(
                      value: lang,
                      child: Row(
                        children: [
                          if (isSelected)
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.accentBlue,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              lang.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            lang.nativeName,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
