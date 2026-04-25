import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/translation_result.dart';
import '../providers/history_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<HistoryProvider>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Translation History Screen',
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Consumer<HistoryProvider>(
                builder: (context, provider, _) {
                  if (provider.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.accentGreen,
                      ),
                    );
                  }
                  if (provider.history.isEmpty) return _buildEmpty();
                  return RefreshIndicator(
                    color: AppTheme.accentGreen,
                    backgroundColor: AppTheme.primaryDark,
                    onRefresh: () => provider.loadHistory(),
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 120),
                      itemCount: provider.history.length,
                      itemBuilder: (ctx, i) =>
                          _HistoryTile(result: provider.history[i]),
                    ),
                  );
                },
              ),
            ),
          ],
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
              gradient: const LinearGradient(
                colors: [AppTheme.accentGreen, AppTheme.accentCyan],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppTheme.glowShadow(AppTheme.accentGreen),
            ),
            child: const Icon(
              Icons.history_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'History',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Recent translations',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Consumer<HistoryProvider>(
            builder: (context, p, child) => p.history.isEmpty
                ? const SizedBox.shrink()
                : Semantics(
                    button: true,
                    label: 'Clear history',
                    child: GestureDetector(
                      onTap: () => _confirmClear(p),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.errorRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.errorRed.withValues(alpha: 0.25),
                            width: 0.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.errorRed,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _confirmClear(HistoryProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.primaryDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        title: const Text(
          'Clear History',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: const Text(
          'Remove all translation history?',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.clearHistory();
            },
            child: const Text(
              'Clear',
              style: TextStyle(color: AppTheme.errorRed),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_rounded,
            color: AppTheme.textMuted.withValues(alpha: 0.3),
            size: 64,
          ),
          const SizedBox(height: 16),
          const Text(
            'No translations yet',
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your translations will appear here',
            style: TextStyle(
              color: AppTheme.textMuted.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final TranslationResult result;
  const _HistoryTile({required this.result});

  IconData get _moduleIcon {
    switch (result.module) {
      case 'text':
        return Icons.text_fields_rounded;
      case 'image':
        return Icons.image_rounded;
      case 'audio':
        return Icons.mic_rounded;
      case 'video':
        return Icons.video_library_rounded;
      default:
        return Icons.translate_rounded;
    }
  }

  Color get _moduleColor {
    switch (result.module) {
      case 'text':
        return AppTheme.accentBlue;
      case 'image':
        return AppTheme.accentPink;
      case 'audio':
        return AppTheme.accentCyan;
      case 'video':
        return AppTheme.accentOrange;
      default:
        return AppTheme.accentGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Translation from ${result.sourceLanguage} to ${result.targetLanguage}',
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_moduleIcon, color: _moduleColor, size: 16),
                const SizedBox(width: 8),
                Text(
                  result.module.toUpperCase(),
                  style: TextStyle(
                    color: _moduleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const Spacer(),
                Text(
                  '${result.sourceLanguage} → ${result.targetLanguage}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: result.translatedText),
                    );
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Copied to clipboard',
                          style: TextStyle(color: Colors.white),
                        ),
                        backgroundColor: AppTheme.accentGreen,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.copy_rounded,
                      color: AppTheme.textMuted.withValues(alpha: 0.5),
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              result.sourceText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              height: 0.5,
              color: Colors.white.withValues(alpha: 0.06),
            ),
            Text(
              result.translatedText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
