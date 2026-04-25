import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';

/// Utility for runtime permission checks with user-friendly dialogs.
class PermissionHelper {
  /// Request camera permission. Returns true if granted.
  static Future<bool> requestCamera(BuildContext context) async {
    final status = await Permission.camera.request();
    if (status.isPermanentlyDenied && context.mounted) {
      _showSettingsDialog(context, 'Camera');
      return false;
    }
    return status.isGranted;
  }

  /// Request microphone permission. Returns true if granted.
  static Future<bool> requestMicrophone(BuildContext context) async {
    final status = await Permission.microphone.request();
    if (status.isPermanentlyDenied && context.mounted) {
      _showSettingsDialog(context, 'Microphone');
      return false;
    }
    return status.isGranted;
  }

  /// Request speech recognition permission. Returns true if granted.
  static Future<bool> requestSpeechRecognition(BuildContext context) async {
    final status = await Permission.speech.request();
    if (status.isPermanentlyDenied && context.mounted) {
      _showSettingsDialog(context, 'Speech Recognition');
      return false;
    }
    return status.isGranted;
  }

  static void _showSettingsDialog(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.primaryDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        title: Text(
          '$feature Permission Required',
          style: const TextStyle(color: AppTheme.textPrimary),
        ),
        content: Text(
          'Please enable $feature access in your device settings to use this feature.',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Open Settings',
                style: TextStyle(color: AppTheme.accentBlue)),
          ),
        ],
      ),
    );
  }
}
